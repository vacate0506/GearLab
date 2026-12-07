package com.gearlab.gearlab

import android.content.ContentValues
import android.content.Context
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.nio.charset.StandardCharsets

/**
 * Injects a compliant Google Motion Photo 1.0 XMP APP1 segment into a JPEG
 * cover image (preserving existing EXIF/ICC segments) and appends the MP4 stream
 * immediately after JPEG EOI, then writes exact raw bytes into MediaStore.
 */
object MotionPhotoMuxer {
  private val xmpHeader: ByteArray
    get() = MotionMediaUtils.XMP_APP1_HEADER

  fun muxMotionPhoto(
    coverJpgPath: String,
    videoMp4Path: String,
    outJpgPath: String,
    presentationTimestampUs: Long,
  ): Boolean {
    val coverFile = File(coverJpgPath)
    val videoFile = File(videoMp4Path)
    if (!coverFile.exists() || !videoFile.exists() || videoFile.length() <= 1024L) {
      return false
    }

    val jpgBytes = coverFile.readBytes()
    if (jpgBytes.size < 4 || (jpgBytes[0].toInt() and 0xFF) != 0xFF || (jpgBytes[1].toInt() and 0xFF) != 0xD8) {
      return false
    }

    val mp4Len = videoFile.length()
    val xmpXml = buildMotionPhotoXmp(mp4Len, presentationTimestampUs)
    val xmpSegment = buildXmpApp1Segment(xmpXml)

    val outFile = File(outJpgPath)
    outFile.parentFile?.mkdirs()
    val tmpFile = File("$outJpgPath.tmp")

    try {
      BufferedOutputStream(FileOutputStream(tmpFile), 65536).use { out ->
        // Write SOI
        out.write(0xFF)
        out.write(0xD8)

        var pos = 2
        var xmpInserted = false
        while (pos + 1 < jpgBytes.size) {
          if ((jpgBytes[pos].toInt() and 0xFF) != 0xFF) {
            // Unexpected raw bytes; flush remainder
            if (!xmpInserted) {
              out.write(xmpSegment)
              xmpInserted = true
            }
            out.write(jpgBytes, pos, jpgBytes.size - pos)
            pos = jpgBytes.size
            break
          }
          val markerStart = pos
          pos++
          while (pos < jpgBytes.size && (jpgBytes[pos].toInt() and 0xFF) == 0xFF) pos++
          if (pos >= jpgBytes.size) break
          val marker = jpgBytes[pos].toInt() and 0xFF
          pos++

          // Before SOS (0xDA), ensure our Motion Photo XMP APP1 is written.
          if (marker == 0xDA) {
            if (!xmpInserted) {
              out.write(xmpSegment)
              xmpInserted = true
            }
            out.write(jpgBytes, markerStart, jpgBytes.size - markerStart)
            pos = jpgBytes.size
            break
          }

          if (marker == 0xD9) {
            if (!xmpInserted) {
              out.write(xmpSegment)
              xmpInserted = true
            }
            out.write(0xFF)
            out.write(0xD9)
            pos = jpgBytes.size
            break
          }

          if (pos + 2 > jpgBytes.size) break
          val segLen = ((jpgBytes[pos].toInt() and 0xFF) shl 8) or (jpgBytes[pos + 1].toInt() and 0xFF)
          val segEnd = pos + segLen
          if (segLen < 2 || segEnd > jpgBytes.size) {
            if (!xmpInserted) {
              out.write(xmpSegment)
              xmpInserted = true
            }
            out.write(jpgBytes, markerStart, jpgBytes.size - markerStart)
            pos = jpgBytes.size
            break
          }

          // Strip any pre-existing XMP APP1 segment so we never emit duplicate XMP.
          val isExistingXmp = marker == 0xE1 &&
            segLen - 2 >= xmpHeader.size &&
            matchesPrefix(jpgBytes, pos + 2, xmpHeader)

          if (!isExistingXmp) {
            out.write(jpgBytes, markerStart, segEnd - markerStart)
            // Place Motion Photo XMP right after APP0 / Exif APP1 for broad compatibility.
            if (!xmpInserted && (marker == 0xE0 || marker == 0xE1)) {
              out.write(xmpSegment)
              xmpInserted = true
            }
          }
          pos = segEnd
        }

        if (!xmpInserted) {
          // Shouldn't happen for valid JPEGs, fail safely.
          return false
        }

        // Stream-append exact MP4 bytes immediately after JPEG EOI.
        BufferedInputStream(FileInputStream(videoFile), 65536).use { mp4In ->
          val buf = ByteArray(65536)
          while (true) {
            val read = mp4In.read(buf)
            if (read <= 0) break
            out.write(buf, 0, read)
          }
        }
        out.flush()
      }

      if (outFile.exists()) outFile.delete()
      if (!tmpFile.renameTo(outFile)) {
        tmpFile.copyTo(outFile, overwrite = true)
        tmpFile.delete()
      }
      return true
    } catch (_: Throwable) {
      try {
        tmpFile.delete()
      } catch (_: Throwable) {
      }
      return false
    }
  }

  /**
   * Copies raw Motion Photo bytes directly into Android MediaStore without
   * re-encoding or stripping the trailing MP4 payload.
   */
  fun saveMotionPhotoToGallery(
    context: Context,
    srcPath: String,
    displayName: String,
    album: String,
  ): Boolean {
    val srcFile = File(srcPath)
    if (!srcFile.exists() || !srcFile.isFile) return false
    val safeName = if (displayName.endsWith(".jpg", ignoreCase = true)) {
      displayName
    } else {
      "$displayName.jpg"
    }

    return try {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
        val resolver = context.contentResolver
        val values = ContentValues().apply {
          put(MediaStore.Images.Media.DISPLAY_NAME, safeName)
          put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg")
          put(
            MediaStore.Images.Media.RELATIVE_PATH,
            "${Environment.DIRECTORY_PICTURES}/$album",
          )
          put(MediaStore.Images.Media.IS_PENDING, 1)
        }
        val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
          ?: return false
        try {
          resolver.openOutputStream(uri)?.use { out ->
            BufferedInputStream(FileInputStream(srcFile), 65536).use { input ->
              input.copyTo(out, 65536)
            }
            out.flush()
          } ?: run {
            resolver.delete(uri, null, null)
            return false
          }
          val ready = ContentValues().apply {
            put(MediaStore.Images.Media.IS_PENDING, 0)
          }
          resolver.update(uri, ready, null, null)
          true
        } catch (_: Throwable) {
          try {
            resolver.delete(uri, null, null)
          } catch (_: Throwable) {
          }
          false
        }
      } else {
        @Suppress("DEPRECATION")
        val picturesDir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES)
        val albumDir = File(picturesDir, album).apply { mkdirs() }
        val dst = File(albumDir, safeName)
        srcFile.copyTo(dst, overwrite = true)
        MediaScannerConnection.scanFile(
          context,
          arrayOf(dst.absolutePath),
          arrayOf("image/jpeg"),
          null,
        )
        true
      }
    } catch (_: Throwable) {
      false
    }
  }

  private fun buildMotionPhotoXmp(mp4Length: Long, presentationTimestampUs: Long): String {
    return """<x:xmpmeta xmlns:x="adobe:ns:meta/" x:xmptk="GearLab">
  <rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">
    <rdf:Description rdf:about=""
        xmlns:GCamera="http://ns.google.com/photos/1.0/camera/"
        xmlns:Container="http://ns.google.com/photos/1.0/container/"
        xmlns:Item="http://ns.google.com/photos/1.0/container/item/"
      GCamera:MotionPhoto="1"
      GCamera:MotionPhotoVersion="1"
      GCamera:MotionPhotoPresentationTimestampUs="$presentationTimestampUs">
      <Container:Directory>
        <rdf:Seq>
          <rdf:li rdf:parseType="Resource">
            <Container:Item
              Item:Mime="image/jpeg"
              Item:Semantic="Primary"/>
          </rdf:li>
          <rdf:li rdf:parseType="Resource">
            <Container:Item
              Item:Mime="video/mp4"
              Item:Semantic="MotionPhoto"
              Item:Length="$mp4Length"
              Item:Padding="0"/>
          </rdf:li>
        </rdf:Seq>
      </Container:Directory>
    </rdf:Description>
  </rdf:RDF>
</x:xmpmeta>"""
  }

  private fun buildXmpApp1Segment(xmpXml: String): ByteArray {
    val xmlBytes = xmpXml.toByteArray(StandardCharsets.UTF_8)
    val payloadLen = xmpHeader.size + xmlBytes.size
    val segLen = payloadLen + 2
    val out = ByteArrayOutputStream(segLen + 2)
    out.write(0xFF)
    out.write(0xE1)
    out.write((segLen shr 8) and 0xFF)
    out.write(segLen and 0xFF)
    out.write(xmpHeader)
    out.write(xmlBytes)
    return out.toByteArray()
  }

  private fun matchesPrefix(data: ByteArray, offset: Int, prefix: ByteArray): Boolean {
    if (offset + prefix.size > data.size) return false
    for (i in prefix.indices) {
      if (data[offset + i] != prefix[i]) return false
    }
    return true
  }
}
