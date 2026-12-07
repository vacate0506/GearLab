package com.gearlab.gearlab

import java.io.BufferedOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.charset.StandardCharsets

data class MotionPhotoInfo(
  val videoPath: String,
  val presentationTimestampUs: Long,
  val durationMs: Long,
  val width: Int,
  val height: Int,
  val hasAudio: Boolean,
)

/**
 * Three-layer Android Motion Photo / Live Photo extractor:
 *  1. Google Motion Photo 1.0 XMP (`Container:Directory` `Item:Semantic="MotionPhoto"`).
 *  2. Legacy Google MicroVideo v1 XMP (`GCamera:MicroVideoOffset`).
 *  3. Binary fallback scanning for ISO BMFF `ftyp` + top-level box validation
 *     (supporting 64-bit `largesize` boxes such as Redmi K90's `mdat`).
 */
object MotionPhotoParser {
  private val validBrands = setOf(
    "mp41", "mp42", "isom", "iso2", "iso5", "iso6", "M4V ", "qt  ", "avc1", "mp71",
  )

  fun extractMotionPhoto(sourcePath: String, outVideoPath: String): MotionPhotoInfo? {
    val srcFile = File(sourcePath)
    if (!srcFile.exists() || !srcFile.isFile) return null
    val fileLen = srcFile.length()
    if (fileLen < 1024L) return null

    var mp4Start = -1L
    var mp4End = fileLen
    var presentationUs = -1L

    RandomAccessFile(srcFile, "r").use { raf ->
      if (raf.readUnsignedByte() != 0xFF || raf.readUnsignedByte() != 0xD8) {
        return null
      }
      val xmp = readXmpFromJpeg(raf)
      if (xmp != null) {
        // Layer 1: Motion Photo 1.0 Container:Directory
        val mp1 = parseMotionPhotoV1(xmp, fileLen)
        if (mp1 != null && isValidFtypAt(raf, mp1.first)) {
          mp4Start = mp1.first
          mp4End = mp1.second
          presentationUs = mp1.third
        }
        // Layer 2: Legacy MicroVideo v1
        if (mp4Start < 0L) {
          val mv = parseMicroVideoV1(xmp, fileLen)
          if (mv != null && isValidFtypAt(raf, mv.first)) {
            mp4Start = mv.first
            mp4End = fileLen
            presentationUs = mv.second
          }
        }
      }

      // Layer 3: Binary scan for MP4 ftyp + valid ISO BMFF boxes (with 64-bit size support)
      if (mp4Start < 0L) {
        val scanned = scanForMp4Range(raf, fileLen)
        if (scanned != null) {
          mp4Start = scanned.first
          mp4End = scanned.second
        }
      }

      if (mp4Start < 0L || mp4End <= mp4Start + 1024L || mp4End > fileLen) {
        return null
      }

      val outFile = File(outVideoPath)
      outFile.parentFile?.mkdirs()
      val tmpFile = File("$outVideoPath.tmp")
      raf.seek(mp4Start)
      BufferedOutputStream(FileOutputStream(tmpFile), 65536).use { out ->
        val buf = ByteArray(65536)
        var remaining = mp4End - mp4Start
        while (remaining > 0L) {
          val toRead = minOf(buf.size.toLong(), remaining).toInt()
          val read = raf.read(buf, 0, toRead)
          if (read <= 0) break
          out.write(buf, 0, read)
          remaining -= read
        }
        out.flush()
      }
      if (outFile.exists()) outFile.delete()
      if (!tmpFile.renameTo(outFile)) {
        tmpFile.copyTo(outFile, overwrite = true)
        tmpFile.delete()
      }
    }

    val probed = MotionMediaUtils.probeVideo(outVideoPath)
    if (probed == null) {
      try {
        File(outVideoPath).delete()
      } catch (_: Throwable) {
      }
      return null
    }
    val resolvedTs = if (presentationUs >= 0L) presentationUs else (probed.durationMs * 500L)
    return MotionPhotoInfo(
      videoPath = outVideoPath,
      presentationTimestampUs = resolvedTs,
      durationMs = probed.durationMs,
      width = probed.width,
      height = probed.height,
      hasAudio = probed.hasAudio,
    )
  }

  private fun readXmpFromJpeg(raf: RandomAccessFile): String? {
    raf.seek(2L)
    val len = raf.length()
    val xmpPrefix = MotionMediaUtils.XMP_APP1_HEADER
    while (raf.filePointer + 4L < len) {
      var b = raf.readUnsignedByte()
      if (b != 0xFF) break
      while (b == 0xFF && raf.filePointer < len) {
        b = raf.readUnsignedByte()
      }
      if (b == 0xDA || b == 0xD9) break // SOS or EOI
      if (b == 0x01 || (b in 0xD0..0xD7)) continue
      val segLen = raf.readUnsignedShort()
      if (segLen < 2) break
      val payloadLen = segLen - 2
      val nextPos = raf.filePointer + payloadLen
      if (nextPos > len) break
      if (b == 0xE1 && payloadLen > xmpPrefix.size && payloadLen <= 256 * 1024) {
        val header = ByteArray(xmpPrefix.size)
        raf.readFully(header)
        if (header.contentEquals(xmpPrefix)) {
          val xmpBytes = ByteArray(payloadLen - xmpPrefix.size)
          raf.readFully(xmpBytes)
          return String(xmpBytes, StandardCharsets.UTF_8)
        }
      }
      raf.seek(nextPos)
    }
    return null
  }

  private fun parseMotionPhotoV1(xmp: String, fileLen: Long): Triple<Long, Long, Long>? {
    val isMotion = Regex("""(?:GCamera|Camera):MotionPhoto\s*=\s*"1"""").containsMatchIn(xmp)
    if (!isMotion) return null
    val ts = Regex("""(?:GCamera|Camera):MotionPhotoPresentationTimestampUs\s*=\s*"(-?\d+)"""")
      .find(xmp)?.groupValues?.get(1)?.toLongOrNull() ?: -1L

    // Match each Container:Item element (attribute style or nested tag style).
    val itemRegex = Regex("""<Container:Item\b([^>]*)/?>""")
    for (match in itemRegex.findAll(xmp)) {
      val attrs = match.groupValues[1]
      val isMotionSemantic = Regex("""Item:Semantic\s*=\s*"MotionPhoto"""").containsMatchIn(attrs)
      val isMp4Mime = Regex("""Item:Mime\s*=\s*"video/(?:mp4|quicktime)"""").containsMatchIn(attrs)
      if (!isMotionSemantic && !isMp4Mime) continue
      val length = Regex("""Item:Length\s*=\s*"(\d+)"""").find(attrs)?.groupValues?.get(1)?.toLongOrNull()
        ?: continue
      val padding = Regex("""Item:Padding\s*=\s*"(\d+)"""").find(attrs)?.groupValues?.get(1)?.toLongOrNull()
        ?: 0L
      val end = fileLen - padding
      val start = end - length
      if (start > 0L && end <= fileLen && length > 1024L) {
        return Triple(start, end, ts)
      }
    }
    return null
  }

  private fun parseMicroVideoV1(xmp: String, fileLen: Long): Pair<Long, Long>? {
    val isMicro = Regex("""GCamera:MicroVideo\s*=\s*"1"""").containsMatchIn(xmp)
    if (!isMicro) return null
    val offset = Regex("""GCamera:MicroVideoOffset\s*=\s*"(\d+)"""")
      .find(xmp)?.groupValues?.get(1)?.toLongOrNull() ?: return null
    val ts = Regex("""GCamera:MicroVideoPresentationTimestampUs\s*=\s*"(-?\d+)"""")
      .find(xmp)?.groupValues?.get(1)?.toLongOrNull() ?: -1L
    val start = fileLen - offset
    if (start > 0L && offset > 1024L) {
      return Pair(start, ts)
    }
    return null
  }

  private fun isValidFtypAt(raf: RandomAccessFile, pos: Long): Boolean {
    if (pos < 0L || pos + 12L > raf.length()) return false
    raf.seek(pos)
    val boxSize = raf.readInt().toLong() and 0xFFFFFFFFL
    if (boxSize < 16L || boxSize > 128L) return false
    val type = ByteArray(4)
    val brand = ByteArray(4)
    raf.readFully(type)
    raf.readFully(brand)
    if (type[0] != 'f'.code.toByte() || type[1] != 't'.code.toByte() ||
      type[2] != 'y'.code.toByte() || type[3] != 'p'.code.toByte()
    ) {
      return false
    }
    val brandStr = String(brand, StandardCharsets.US_ASCII)
    return validBrands.contains(brandStr)
  }

  private fun scanForMp4Range(raf: RandomAccessFile, fileLen: Long): Pair<Long, Long>? {
    val chunkSize = 65536
    val overlap = 16
    val buf = ByteArray(chunkSize + overlap)
    var pos = 0L
    while (pos < fileLen) {
      raf.seek(pos)
      val read = raf.read(buf, 0, minOf(buf.size.toLong(), fileLen - pos).toInt())
      if (read < 12) break
      var i = 4
      while (i + 8 <= read) {
        if (buf[i] == 'f'.code.toByte() &&
          buf[i + 1] == 't'.code.toByte() &&
          buf[i + 2] == 'y'.code.toByte() &&
          buf[i + 3] == 'p'.code.toByte()
        ) {
          val candidate = pos + i - 4
          if (isValidFtypAt(raf, candidate)) {
            val validatedEnd = validateMp4Boxes(raf, candidate, fileLen)
            if (validatedEnd != null) {
              return Pair(candidate, validatedEnd)
            }
          }
        }
        i++
      }
      if (pos + read >= fileLen) break
      pos += chunkSize
    }
    return null
  }

  /**
   * Walks ISO BMFF top-level boxes starting at [start], supporting 64-bit
   * `largesize` (`size == 1`), and verifies a `moov` box is present.
   */
  private fun validateMp4Boxes(raf: RandomAccessFile, start: Long, fileLen: Long): Long? {
    var cur = start
    var hasMoov = false
    val typeBytes = ByteArray(4)
    while (cur + 8L <= fileLen) {
      raf.seek(cur)
      val rawSize = raf.readInt().toLong() and 0xFFFFFFFFL
      raf.readFully(typeBytes)
      val type = String(typeBytes, StandardCharsets.US_ASCII)
      val boxSize: Long = when (rawSize) {
        0L -> fileLen - cur
        1L -> {
          if (cur + 16L > fileLen) break
          raf.readLong()
        }
        else -> rawSize
      }
      if (boxSize < 8L || cur + boxSize > fileLen) break
      if (type == "moov") hasMoov = true
      cur += boxSize
    }
    return if (hasMoov && cur > start + 1024L) cur else null
  }
}
