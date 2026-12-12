package com.gearlab.gearlab

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.annotation.OptIn
import androidx.media3.common.Effect
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.Size
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.BitmapOverlay
import androidx.media3.effect.Crop
import androidx.media3.effect.OverlayEffect
import androidx.media3.effect.OverlaySettings
import androidx.media3.effect.Presentation
import androidx.media3.effect.VideoCompositorSettings
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.Transformer
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference
import kotlin.math.max
import kotlin.math.min

data class MotionCellSpec(
  val videoPath: String,
  val left: Float,
  val top: Float,
  val width: Float,
  val height: Float,
  val cropAlignX: Float,
  val cropAlignY: Float,
  val presentationTimestampUs: Long,
  val durationMs: Long,
  val videoWidth: Int,
  val videoHeight: Int,
  val hasAudio: Boolean,
)

/**
 * Hardware-accelerated GPU Motion Photo composer powered by AndroidX Media3
 * Transformer.
 *
 * Uses mini-batch compositing (at most [BATCH_SIZE] new live video tracks per
 * pass -> at most 3 concurrent hardware decoders at any time) so even 9-grid
 * all-live collages never exhaust MediaCodec decoder limits or spike RAM.
 */
@OptIn(UnstableApi::class)
object CollageMotionComposer {
  private const val BATCH_SIZE = 2
  private const val MIN_DURATION_MS = 1500L
  private const val MAX_DURATION_MS = 3000L
  private const val IMAGE_FPS = 30
  private const val TRANSFORM_TIMEOUT_SECONDS = 90L

  private val mainHandler = Handler(Looper.getMainLooper())
  private val activeTransformer = AtomicReference<Transformer?>(null)
  private val activeLatch = AtomicReference<CountDownLatch?>(null)
  private val cancelGen = AtomicLong(0L)

  /**
   * Captures a monotonic job generation on the caller thread before dispatching
   * onto [motionExecutor], avoiding a race where [cancelActive] fires before the
   * queued worker starts.
   */
  fun beginJob(): Long = cancelGen.incrementAndGet()

  fun isCancelled(jobGen: Long): Boolean = cancelGen.get() != jobGen

  fun cancelActive() {
    cancelGen.incrementAndGet()
    val t = activeTransformer.getAndSet(null)
    if (t != null) {
      if (Looper.myLooper() == Looper.getMainLooper()) {
        try {
          t.cancel()
        } catch (_: Throwable) {
        }
      } else {
        mainHandler.post {
          try {
            t.cancel()
          } catch (_: Throwable) {
          }
        }
      }
    }
    // Media3 Transformer.cancel() does not invoke Listener callbacks; release
    // the waiting latch after cancellation so the worker thread cannot deadlock.
    activeLatch.getAndSet(null)?.countDown()
  }

  fun composeCollageMotionVideo(
    context: Context,
    outputWidth: Int,
    outputHeight: Int,
    basePngPath: String,
    overlayPngPath: String?,
    cells: List<MotionCellSpec>,
    keepFirstAudio: Boolean,
    outMp4Path: String,
    jobGen: Long = cancelGen.get(),
  ): Long? {
    if (isCancelled(jobGen) || cells.isEmpty() || !File(basePngPath).exists()) return null
    val outW = evenDim(outputWidth)
    val outH = evenDim(outputHeight)
    val cacheRoot = File(context.cacheDir, "GearLab").apply { mkdirs() }
    val workDir = File(cacheRoot, "motion_work_${System.nanoTime()}").apply { mkdirs() }
    val tempFiles = mutableListOf<File>()
    var overlayBitmap: Bitmap? = null

    try {
      // Probe missing metadata safely so duration & aspect are always accurate.
      val resolvedCells = cells.map { resolveCellMetadata(it) }.filter {
        it.durationMs > 100L && it.videoWidth > 0 && it.videoHeight > 0 && File(it.videoPath).exists()
      }
      if (resolvedCells.isEmpty()) return null

      val targetDurationMs = resolvedCells
        .maxOf { it.durationMs }
        .coerceIn(MIN_DURATION_MS, MAX_DURATION_MS)

      val audioCellIndex = if (keepFirstAudio) {
        resolvedCells.indexOfFirst { it.hasAudio }
      } else {
        -1
      }

      if (!overlayPngPath.isNullOrEmpty() && File(overlayPngPath).exists()) {
        overlayBitmap = BitmapFactory.decodeFile(overlayPngPath)
      }

      val batches = resolvedCells.chunked(BATCH_SIZE)
      var currentBgPath = basePngPath
      var currentBgIsVideo = false
      var bgAlreadyHasAudio = false

      for (batchIdx in batches.indices) {
        if (isCancelled(jobGen)) return null
        val batch = batches[batchIdx]
        val isFinalPass = batchIdx == batches.lastIndex
        val passOutFile = if (isFinalPass) {
          File(outMp4Path).also { it.parentFile?.mkdirs() }
        } else {
          File(workDir, "pass_$batchIdx.mp4").also { tempFiles.add(it) }
        }

        val sequences = mutableListOf<EditedMediaItemSequence>()
        // Snapshot whether the *previous* pass already contains audio before
        // updating bgAlreadyHasAudio for the current batch's cells.
        val prevBgHadAudio = bgAlreadyHasAudio

        // DefaultVideoCompositor draws sequences in REVERSE order (size-1 down to 0),
        // so live video cells MUST come FIRST (indices 0..batch.size-1, drawn on top)
        // and the opaque background (base.png / prevPass.mp4) MUST come LAST
        // (index == batch.size, drawn first as deepest background).
        for (localIdx in batch.indices) {
          val globalIdx = batchIdx * BATCH_SIZE + localIdx
          val cell = batch[localIdx]
          val includeAudio = (globalIdx == audioCellIndex)
          if (includeAudio) {
            bgAlreadyHasAudio = true
          }
          val cellSeq = buildCellSequence(
            cell = cell,
            outW = outW,
            outH = outH,
            targetDurationMs = targetDurationMs,
            includeAudio = includeAudio,
            workDir = workDir,
            tempFiles = tempFiles,
          )
          sequences.add(cellSeq)
        }

        // Last sequence (inputId == batch.size): Background (base.png on pass 0,
        // or previous pass video on pass > 0). Add +200ms cushion on static base.png
        // so it never ends before VFR primary video frames finish.
        val bgSequence = if (!currentBgIsVideo) {
          val bgItem = EditedMediaItem.Builder(MediaItem.fromUri(Uri.fromFile(File(currentBgPath))))
            .setDurationUs((targetDurationMs + 200L) * 1000L)
            .setFrameRate(IMAGE_FPS)
            .setRemoveAudio(true)
            .setEffects(
              Effects(
                emptyList(),
                listOf(
                  Presentation.createForWidthAndHeight(
                    outW,
                    outH,
                    Presentation.LAYOUT_STRETCH_TO_FIT,
                  ),
                ),
              ),
            )
            .build()
          EditedMediaItemSequence(listOf(bgItem))
        } else {
          val bgItem = EditedMediaItem.Builder(MediaItem.fromUri(Uri.fromFile(File(currentBgPath))))
            .setRemoveAudio(!prevBgHadAudio)
            .build()
          EditedMediaItemSequence(listOf(bgItem))
        }
        sequences.add(bgSequence)

        val compositorSettings = object : VideoCompositorSettings {
          override fun getOutputSize(inputSizes: List<Size>): Size = Size(outW, outH)

          override fun getOverlaySettings(
            inputId: Int,
            presentationTimeUs: Long,
          ): OverlaySettings {
            // Last input is full-canvas background; indices 0..batch.size-1 are live cells.
            if (inputId < 0 || inputId >= batch.size) {
              return OverlaySettings.Builder().build()
            }
            val c = batch[inputId]
            val centerNdcX = (c.left + c.width * 0.5f) * 2.0f - 1.0f
            val centerNdcY = 1.0f - (c.top + c.height * 0.5f) * 2.0f
            return OverlaySettings.Builder()
              .setScale(c.width, c.height)
              .setOverlayFrameAnchor(0.0f, 0.0f)
              .setBackgroundFrameAnchor(centerNdcX, centerNdcY)
              .build()
          }
        }

        val compBuilder = Composition.Builder(sequences)
          .setVideoCompositorSettings(compositorSettings)
          .setHdrMode(Composition.HDR_MODE_TONE_MAP_HDR_TO_SDR_USING_OPEN_GL)

        if (isFinalPass && overlayBitmap != null) {
          val bmpOverlay = BitmapOverlay.createStaticBitmapOverlay(overlayBitmap)
          compBuilder.setEffects(Effects(emptyList(), listOf(OverlayEffect(listOf(bmpOverlay)))))
        }

        val ok = runTransformerBlocking(context, compBuilder.build(), passOutFile, jobGen)
        if (!ok || isCancelled(jobGen)) return null

        currentBgPath = passOutFile.absolutePath
        currentBgIsVideo = true
      }

      // Return centered presentation timestamp in microseconds for XMP.
      return targetDurationMs * 500L
    } catch (_: Throwable) {
      return null
    } finally {
      overlayBitmap?.recycle()
      for (f in tempFiles) {
        try {
          f.delete()
        } catch (_: Throwable) {
        }
      }
      try {
        workDir.deleteRecursively()
      } catch (_: Throwable) {
      }
    }
  }

  /**
   * Composes a single dynamic slice tile (e.g. one tile of a 3x3 / 1x3 / 2x2
   * social slice) in a single fast GPU pass.
   */
  fun composeSliceMotionVideo(
    context: Context,
    videoPath: String,
    outputWidth: Int,
    outputHeight: Int,
    fullCanvasAspect: Float,
    cropAlignX: Float,
    cropAlignY: Float,
    col: Int,
    row: Int,
    cols: Int,
    rows: Int,
    overlayPngPath: String?,
    keepAudio: Boolean,
    outMp4Path: String,
    jobGen: Long = cancelGen.get(),
  ): Long? {
    if (isCancelled(jobGen) || !File(videoPath).exists() || cols <= 0 || rows <= 0) return null
    val outW = evenDim(outputWidth)
    val outH = evenDim(outputHeight)
    var overlayBitmap: Bitmap? = null

    try {
      val info = MotionMediaUtils.probeVideo(videoPath) ?: return null
      val targetDurationMs = info.durationMs.coerceIn(MIN_DURATION_MS, MAX_DURATION_MS)
      val srcAspect = info.width.toFloat() / info.height.toFloat()

      // 1. Compute full-canvas NDC crop window [-1, 1] matching BoxFit.cover + cropAlign.
      val (outerL, outerR, outerB, outerT) = computeCoverCropNdc(
        srcAspect = srcAspect,
        dstAspect = fullCanvasAspect,
        alignX = cropAlignX,
        alignY = cropAlignY,
      )

      // 2. Sub-slice the NDC window to exact tile (col, row).
      val spanX = outerR - outerL
      val spanY = outerT - outerB
      val tileL = (outerL + spanX * (col.toFloat() / cols.toFloat())).coerceIn(-1f, 1f)
      val tileR = (outerL + spanX * ((col + 1).toFloat() / cols.toFloat())).coerceIn(-1f, 1f)
      val tileT = (outerT - spanY * (row.toFloat() / rows.toFloat())).coerceIn(-1f, 1f)
      val tileB = (outerT - spanY * ((row + 1).toFloat() / rows.toFloat())).coerceIn(-1f, 1f)

      val mediaItemBuilder = MediaItem.Builder().setUri(Uri.fromFile(File(videoPath)))
      if (info.durationMs > targetDurationMs + 80L) {
        val startMs = ((info.durationMs - targetDurationMs) / 2L).coerceAtLeast(0L)
        mediaItemBuilder.setClippingConfiguration(
          MediaItem.ClippingConfiguration.Builder()
            .setStartPositionMs(startMs)
            .setEndPositionMs(startMs + targetDurationMs)
            .build(),
        )
      }

      val effects = mutableListOf<Effect>(
        Crop(tileL, tileR, tileB, tileT),
        Presentation.createForWidthAndHeight(outW, outH, Presentation.LAYOUT_STRETCH_TO_FIT),
      )
      if (!overlayPngPath.isNullOrEmpty() && File(overlayPngPath).exists()) {
        overlayBitmap = BitmapFactory.decodeFile(overlayPngPath)
        if (overlayBitmap != null) {
          effects.add(OverlayEffect(listOf(BitmapOverlay.createStaticBitmapOverlay(overlayBitmap))))
        }
      }

      val editedItem = EditedMediaItem.Builder(mediaItemBuilder.build())
        .setRemoveAudio(!(keepAudio && info.hasAudio))
        .setEffects(Effects(emptyList(), effects))
        .build()

      val composition = Composition.Builder(listOf(EditedMediaItemSequence(listOf(editedItem))))
        .setHdrMode(Composition.HDR_MODE_TONE_MAP_HDR_TO_SDR_USING_OPEN_GL)
        .build()

      val outFile = File(outMp4Path).also { it.parentFile?.mkdirs() }
      val ok = runTransformerBlocking(context, composition, outFile, jobGen)
      return if (ok && !isCancelled(jobGen)) targetDurationMs * 500L else null
    } catch (_: Throwable) {
      return null
    } finally {
      overlayBitmap?.recycle()
    }
  }

  private fun buildCellSequence(
    cell: MotionCellSpec,
    outW: Int,
    outH: Int,
    targetDurationMs: Long,
    includeAudio: Boolean,
    workDir: File,
    tempFiles: MutableList<File>,
  ): EditedMediaItemSequence {
    val srcAspect = cell.videoWidth.toFloat() / cell.videoHeight.toFloat()
    val dstAspect = (cell.width * outW) / (cell.height * outH)
    val (cropL, cropR, cropB, cropT) = computeCoverCropNdc(
      srcAspect = srcAspect,
      dstAspect = dstAspect,
      alignX = cell.cropAlignX,
      alignY = cell.cropAlignY,
    )
    val videoEffects = Effects(
      emptyList(),
      listOf(
        Crop(cropL, cropR, cropB, cropT),
        Presentation.createForWidthAndHeight(outW, outH, Presentation.LAYOUT_STRETCH_TO_FIT),
      ),
    )

    val mediaBuilder = MediaItem.Builder().setUri(Uri.fromFile(File(cell.videoPath)))
    if (cell.durationMs > targetDurationMs + 80L) {
      val centerMs = if (cell.presentationTimestampUs > 0L) {
        cell.presentationTimestampUs / 1000L
      } else {
        cell.durationMs / 2L
      }
      val startMs = (centerMs - targetDurationMs / 2L)
        .coerceIn(0L, max(0L, cell.durationMs - targetDurationMs))
      mediaBuilder.setClippingConfiguration(
        MediaItem.ClippingConfiguration.Builder()
          .setStartPositionMs(startMs)
          .setEndPositionMs(startMs + targetDurationMs)
          .build(),
      )
    }

    val mainItem = EditedMediaItem.Builder(mediaBuilder.build())
      .setRemoveAudio(!includeAudio)
      .setEffects(videoEffects)
      .build()

    val items = mutableListOf(mainItem)

    // Smoothly freeze on the last frame if this clip is shorter than targetDurationMs.
    val padMs = targetDurationMs - cell.durationMs
    if (padMs > 80L) {
      val lastFrameFile = extractLastFramePng(cell.videoPath, cell.durationMs, workDir)
      if (lastFrameFile != null) {
        tempFiles.add(lastFrameFile)
        val freezeItem = EditedMediaItem.Builder(MediaItem.fromUri(Uri.fromFile(lastFrameFile)))
          .setDurationUs(padMs * 1000L)
          .setFrameRate(IMAGE_FPS)
          .setRemoveAudio(true)
          .setEffects(videoEffects)
          .build()
        items.add(freezeItem)
      }
    }

    return EditedMediaItemSequence(items)
  }

  private fun computeCoverCropNdc(
    srcAspect: Float,
    dstAspect: Float,
    alignX: Float,
    alignY: Float,
  ): FloatArray {
    if (srcAspect <= 0f || dstAspect <= 0f) return floatArrayOf(-1f, 1f, -1f, 1f)
    val dx = alignX.coerceIn(-1f, 1f)
    val dy = alignY.coerceIn(-1f, 1f)
    return if (srcAspect > dstAspect) {
      val keepW = (dstAspect / srcAspect).coerceIn(0.05f, 1.0f)
      val maxShift = 1.0f - keepW
      val centerX = dx * maxShift
      floatArrayOf(
        (centerX - keepW).coerceIn(-1f, 1f),
        (centerX + keepW).coerceIn(-1f, 1f),
        -1f,
        1f,
      )
    } else {
      val keepH = (srcAspect / dstAspect).coerceIn(0.05f, 1.0f)
      val maxShift = 1.0f - keepH
      // Flutter dy=-1 is top (+1 in OpenGL NDC), dy=+1 is bottom (-1 in OpenGL NDC).
      val centerY = -dy * maxShift
      floatArrayOf(
        -1f,
        1f,
        (centerY - keepH).coerceIn(-1f, 1f),
        (centerY + keepH).coerceIn(-1f, 1f),
      )
    }
  }

  private fun extractLastFramePng(videoPath: String, durationMs: Long, workDir: File): File? {
    val retriever = MediaMetadataRetriever()
    var bmp: Bitmap? = null
    return try {
      retriever.setDataSource(videoPath)
      val timeUs = max(0L, (durationMs - 60L) * 1000L)
      bmp = retriever.getFrameAtTime(timeUs, MediaMetadataRetriever.OPTION_CLOSEST_SYNC)
        ?: retriever.getFrameAtTime(0L)
      if (bmp == null) return null
      val outFile = File(workDir, "last_${System.nanoTime()}.png")
      FileOutputStream(outFile).use { stream ->
        bmp.compress(Bitmap.CompressFormat.PNG, 100, stream)
      }
      outFile
    } catch (_: Throwable) {
      null
    } finally {
      bmp?.recycle()
      try {
        retriever.release()
      } catch (_: Throwable) {
      }
    }
  }

  private fun resolveCellMetadata(cell: MotionCellSpec): MotionCellSpec {
    if (cell.durationMs > 100L && cell.videoWidth > 0 && cell.videoHeight > 0) {
      return cell
    }
    val probed = MotionMediaUtils.probeVideo(cell.videoPath) ?: return cell
    return cell.copy(
      durationMs = probed.durationMs,
      videoWidth = probed.width,
      videoHeight = probed.height,
      hasAudio = probed.hasAudio,
    )
  }

  private fun runTransformerBlocking(
    context: Context,
    composition: Composition,
    outFile: File,
    jobGen: Long,
  ): Boolean {
    if (isCancelled(jobGen)) return false
    if (outFile.exists()) outFile.delete()
    val latch = CountDownLatch(1)
    activeLatch.set(latch)
    val succeeded = AtomicBoolean(false)

    mainHandler.post {
      if (isCancelled(jobGen)) {
        activeLatch.compareAndSet(latch, null)
        latch.countDown()
        return@post
      }
      try {
        val transformer = Transformer.Builder(context.applicationContext)
          .setVideoMimeType(MimeTypes.VIDEO_H264)
          .addListener(
            object : Transformer.Listener {
              override fun onCompleted(composition: Composition, exportResult: ExportResult) {
                activeTransformer.set(null)
                activeLatch.compareAndSet(latch, null)
                succeeded.set(!isCancelled(jobGen) && outFile.exists() && outFile.length() > 1024L)
                latch.countDown()
              }

              override fun onError(
                composition: Composition,
                exportResult: ExportResult,
                exportException: ExportException,
              ) {
                activeTransformer.set(null)
                activeLatch.compareAndSet(latch, null)
                succeeded.set(false)
                latch.countDown()
              }
            },
          )
          .build()
        activeTransformer.set(transformer)
        transformer.start(composition, outFile.absolutePath)
      } catch (_: Throwable) {
        activeTransformer.set(null)
        activeLatch.compareAndSet(latch, null)
        succeeded.set(false)
        latch.countDown()
      }
    }

    val completedInTime = try {
      latch.await(TRANSFORM_TIMEOUT_SECONDS, TimeUnit.SECONDS)
    } catch (_: InterruptedException) {
      false
    }
    if (!completedInTime) {
      if (cancelGen.compareAndSet(jobGen, jobGen + 1L)) {
        val t = activeTransformer.getAndSet(null)
        if (t != null) {
          mainHandler.post {
            try {
              t.cancel()
            } catch (_: Throwable) {
            }
          }
        }
        activeLatch.compareAndSet(latch, null)
      }
      return false
    }
    if (isCancelled(jobGen)) {
      try {
        if (outFile.exists()) outFile.delete()
      } catch (_: Throwable) {
      }
      return false
    }
    return succeeded.get()
  }

  private fun evenDim(v: Int): Int {
    val clamped = min(max(v, 16), 1440)
    return (clamped + 1) and 1.inv()
  }
}
