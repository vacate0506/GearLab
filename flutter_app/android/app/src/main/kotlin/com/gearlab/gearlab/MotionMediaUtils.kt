package com.gearlab.gearlab

import android.media.MediaMetadataRetriever
import java.nio.charset.StandardCharsets

data class ProbedVideo(
  val durationMs: Long,
  val width: Int,
  val height: Int,
  val hasAudio: Boolean,
)

/**
 * Shared Motion Photo constants and video metadata probing helper used by
 * [MotionPhotoParser], [MotionPhotoMuxer], and [CollageMotionComposer].
 */
object MotionMediaUtils {
  val XMP_APP1_HEADER: ByteArray =
    "http://ns.adobe.com/xap/1.0/\u0000".toByteArray(StandardCharsets.US_ASCII)

  fun probeVideo(videoPath: String): ProbedVideo? {
    val retriever = MediaMetadataRetriever()
    return try {
      retriever.setDataSource(videoPath)
      val durationMs = retriever
        .extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
        ?.toLongOrNull() ?: 0L
      val rawW = retriever
        .extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)
        ?.toIntOrNull() ?: 0
      val rawH = retriever
        .extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)
        ?.toIntOrNull() ?: 0
      val rot = retriever
        .extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)
        ?.toIntOrNull() ?: 0
      val hasAudio = retriever
        .extractMetadata(MediaMetadataRetriever.METADATA_KEY_HAS_AUDIO) == "yes"
      if (durationMs <= 100L || rawW <= 0 || rawH <= 0) return null
      val displayW = if (rot == 90 || rot == 270) rawH else rawW
      val displayH = if (rot == 90 || rot == 270) rawW else rawH
      ProbedVideo(
        durationMs = durationMs,
        width = displayW,
        height = displayH,
        hasAudio = hasAudio,
      )
    } catch (_: Throwable) {
      null
    } finally {
      try {
        retriever.release()
      } catch (_: Throwable) {
      }
    }
  }
}
