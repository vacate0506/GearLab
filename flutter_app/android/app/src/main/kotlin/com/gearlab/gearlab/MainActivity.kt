package com.gearlab.gearlab

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.provider.OpenableColumns
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
  companion object {
    private const val REQ_PICK_IMAGES = 4109
    private const val REQ_GALLERY_PERMISSION = 4110
  }

  private val encodeExecutor = Executors.newSingleThreadExecutor()
  private val motionExecutor = Executors.newSingleThreadExecutor()
  private val galleryExecutor = Executors.newFixedThreadPool(3)
  private var platformChannel: MethodChannel? = null
  private var previewManager: MotionPreviewManager? = null
  private var pendingPickResult: MethodChannel.Result? = null
  private var pendingGalleryPermResult: MethodChannel.Result? = null

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "gearlab/platform")
    platformChannel = channel
    previewManager = MotionPreviewManager(flutterEngine.renderer) {
      runOnUiThread {
        try {
          platformChannel?.invokeMethod("onMotionPreviewCompleted", null)
        } catch (_: Throwable) {
        }
      }
    }

    channel
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "openUrl" -> handleOpenUrl(call.arguments as? String, result)
          "encodeJpgFromRawFile" -> handleEncodeJpg(call, result)
          "pickImagePaths" -> handlePickImagePaths(result)
          "requestGalleryPermission" -> handleRequestGalleryPermission(call, result)
          "listGalleryAlbums" -> handleListGalleryAlbums(result)
          "listGalleryAssets" -> handleListGalleryAssets(call, result)
          "loadGalleryThumbnail" -> handleLoadGalleryThumbnail(call, result)
          "loadGalleryPreview" -> handleLoadGalleryPreview(call, result)
          "extractGalleryMotionVideo" -> handleExtractGalleryMotionVideo(call, result)
          "copyGalleryAssets" -> handleCopyGalleryAssets(call, result)
          "extractMotionPhoto" -> handleExtractMotionPhoto(call, result)
          "composeCollageMotionPhoto" -> handleComposeCollageMotion(call, result)
          "composeSliceMotionPhoto" -> handleComposeSliceMotion(call, result)
          "cancelMotionCompose" -> {
            CollageMotionComposer.cancelActive()
            result.success(true)
          }
          "saveMotionPhotoToGallery" -> handleSaveMotionPhotoToGallery(call, result)
          "startMotionPreview" -> handleStartMotionPreview(call, result)
          "stopMotionPreview" -> {
            previewManager?.stopAll()
            result.success(true)
          }
          else -> result.notImplemented()
        }
      }
  }

  private fun handleOpenUrl(url: String?, result: MethodChannel.Result) {
    if (url == null || (!url.startsWith("https://") && !url.startsWith("http://"))) {
      result.success(false)
      return
    }
    try {
      val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
      }
      startActivity(intent)
      result.success(true)
    } catch (_: Throwable) {
      result.success(false)
    }
  }

  private fun handlePickImagePaths(result: MethodChannel.Result) {
    if (pendingPickResult != null) {
      result.success(emptyList<String>())
      return
    }
    pendingPickResult = result
    try {
      val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        Intent(MediaStore.ACTION_PICK_IMAGES).apply {
          type = "image/*"
          val maxLimit = minOf(50, MediaStore.getPickImagesMaxLimit())
          putExtra(MediaStore.EXTRA_PICK_IMAGES_MAX, maxLimit)
        }
      } else {
        Intent(Intent.ACTION_GET_CONTENT).apply {
          type = "image/*"
          addCategory(Intent.CATEGORY_OPENABLE)
          putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
        }
      }
      @Suppress("DEPRECATION")
      startActivityForResult(intent, REQ_PICK_IMAGES)
    } catch (_: Throwable) {
      pendingPickResult = null
      result.success(emptyList<String>())
    }
  }

  private fun currentGalleryPermissionState(): String {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
      val full = ContextCompat.checkSelfPermission(
        this,
        Manifest.permission.READ_MEDIA_IMAGES,
      ) == PackageManager.PERMISSION_GRANTED
      if (full) return "granted"
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
        val selected = ContextCompat.checkSelfPermission(
          this,
          Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED,
        ) == PackageManager.PERMISSION_GRANTED
        if (selected) return "limited"
      }
      return "denied"
    }
    val legacy = ContextCompat.checkSelfPermission(
      this,
      Manifest.permission.READ_EXTERNAL_STORAGE,
    ) == PackageManager.PERMISSION_GRANTED
    return if (legacy) "granted" else "denied"
  }

  private fun handleRequestGalleryPermission(
    call: io.flutter.plugin.common.MethodCall,
    result: MethodChannel.Result,
  ) {
    val forcePrompt = call.argument<Boolean>("forcePrompt") ?: false
    val state = currentGalleryPermissionState()
    if (!forcePrompt && (state == "granted" || state == "limited")) {
      result.success(state)
      return
    }
    if (pendingGalleryPermResult != null) {
      result.success(state)
      return
    }
    val perms = when {
      Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE -> arrayOf(
        Manifest.permission.READ_MEDIA_IMAGES,
        Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED,
      )
      Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU -> arrayOf(
        Manifest.permission.READ_MEDIA_IMAGES,
      )
      else -> arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)
    }
    pendingGalleryPermResult = result
    ActivityCompat.requestPermissions(this, perms, REQ_GALLERY_PERMISSION)
  }

  override fun onRequestPermissionsResult(
    requestCode: Int,
    permissions: Array<out String>,
    grantResults: IntArray,
  ) {
    if (requestCode == REQ_GALLERY_PERMISSION) {
      val callback = pendingGalleryPermResult
      pendingGalleryPermResult = null
      callback?.success(currentGalleryPermissionState())
      return
    }
    super.onRequestPermissionsResult(requestCode, permissions, grantResults)
  }

  private fun handleListGalleryAlbums(result: MethodChannel.Result) {
    if (galleryExecutor.isShutdown) {
      result.success(emptyList<Map<String, Any>>())
      return
    }
    galleryExecutor.execute {
      val albums = try {
        AndroidGalleryStore.listAlbums(contentResolver)
      } catch (_: Throwable) {
        emptyList()
      }
      runOnUiThread {
        try {
          result.success(albums)
        } catch (_: Throwable) {
        }
      }
    }
  }

  private fun handleListGalleryAssets(
    call: io.flutter.plugin.common.MethodCall,
    result: MethodChannel.Result,
  ) {
    if (galleryExecutor.isShutdown) {
      result.success(emptyList<Map<String, Any>>())
      return
    }
    val bucketId = call.argument<String>("bucketId")
    val offset = call.argument<Int>("offset") ?: 0
    val limit = call.argument<Int>("limit") ?: 80
    val motionOnly = call.argument<Boolean>("motionOnly") ?: false
    val descending = call.argument<Boolean>("descending") ?: true
    galleryExecutor.execute {
      val assets = try {
        AndroidGalleryStore.listAssets(
          contentResolver,
          bucketId,
          offset,
          limit,
          motionOnly,
          descending,
        )
      } catch (_: Throwable) {
        emptyList()
      }
      runOnUiThread {
        try {
          result.success(assets)
        } catch (_: Throwable) {
        }
      }
    }
  }

  private fun handleLoadGalleryThumbnail(
    call: io.flutter.plugin.common.MethodCall,
    result: MethodChannel.Result,
  ) {
    if (galleryExecutor.isShutdown) {
      result.success(null)
      return
    }
    val mediaId = call.argument<String>("id")?.toLongOrNull()
    val size = call.argument<Int>("size") ?: 256
    if (mediaId == null) {
      result.success(null)
      return
    }
    galleryExecutor.execute {
      val bytes = try {
        AndroidGalleryStore.loadThumbnail(contentResolver, mediaId, size)
      } catch (_: Throwable) {
        null
      }
      runOnUiThread {
        try {
          result.success(bytes)
        } catch (_: Throwable) {
        }
      }
    }
  }

  private fun handleLoadGalleryPreview(
    call: io.flutter.plugin.common.MethodCall,
    result: MethodChannel.Result,
  ) {
    if (galleryExecutor.isShutdown) {
      result.success(null)
      return
    }
    val mediaId = call.argument<String>("id")?.toLongOrNull()
    val maxEdge = call.argument<Int>("maxEdge") ?: 2048
    if (mediaId == null) {
      result.success(null)
      return
    }
    galleryExecutor.execute {
      val bytes = try {
        AndroidGalleryStore.loadPreview(contentResolver, mediaId, maxEdge)
      } catch (_: Throwable) {
        null
      }
      runOnUiThread {
        try {
          result.success(bytes)
        } catch (_: Throwable) {
        }
      }
    }
  }

  private fun handleExtractGalleryMotionVideo(
    call: io.flutter.plugin.common.MethodCall,
    result: MethodChannel.Result,
  ) {
    if (galleryExecutor.isShutdown) {
      result.success(null)
      return
    }
    val mediaId = call.argument<String>("id")?.toLongOrNull()
    if (mediaId == null) {
      result.success(null)
      return
    }
    galleryExecutor.execute {
      val videoPath = try {
        AndroidGalleryStore.extractMotionPreviewVideo(contentResolver, cacheDir, mediaId)
      } catch (_: Throwable) {
        null
      }
      runOnUiThread {
        try {
          result.success(videoPath)
        } catch (_: Throwable) {
        }
      }
    }
  }

  private fun handleCopyGalleryAssets(
    call: io.flutter.plugin.common.MethodCall,
    result: MethodChannel.Result,
  ) {
    if (encodeExecutor.isShutdown) {
      result.success(emptyList<String>())
      return
    }
    val raw = call.argument<List<Map<String, Any?>>>("assets") ?: emptyList()
    val pairs = raw.mapNotNull { item ->
      val id = (item["id"] as? String)?.toLongOrNull() ?: return@mapNotNull null
      val name = (item["name"] as? String) ?: "photo_$id.jpg"
      id to name
    }
    encodeExecutor.execute {
      val copied = try {
        AndroidGalleryStore.copyAssetsToCache(contentResolver, cacheDir, pairs)
      } catch (_: Throwable) {
        emptyList()
      }
      runOnUiThread {
        try {
          result.success(copied)
        } catch (_: Throwable) {
        }
      }
    }
  }

  @Deprecated("Deprecated in Java")
  override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
    if (requestCode == REQ_PICK_IMAGES) {
      val callback = pendingPickResult
      pendingPickResult = null
      if (callback == null) return
      if (resultCode != Activity.RESULT_OK || data == null) {
        callback.success(emptyList<String>())
        return
      }
      val uris = mutableListOf<Uri>()
      val clip = data.clipData
      if (clip != null) {
        for (i in 0 until clip.itemCount) {
          clip.getItemAt(i)?.uri?.let { uris.add(it) }
        }
      } else {
        data.data?.let { uris.add(it) }
      }
      if (uris.isEmpty() || encodeExecutor.isShutdown) {
        callback.success(emptyList<String>())
        return
      }
      encodeExecutor.execute {
        val copied = mutableListOf<String>()
        val targetDir = File(cacheDir, "picked_media").apply { mkdirs() }
        val stamp = System.currentTimeMillis()
        for ((index, uri) in uris.withIndex()) {
          try {
            val rawName = queryDisplayName(uri) ?: "photo_${stamp}_$index.jpg"
            val safeName = rawName.replace(Regex("[^A-Za-z0-9._-]"), "_")
            val itemDir = File(targetDir, "pick_${stamp}_$index").apply { mkdirs() }
            val outFile = File(itemDir, safeName)
            contentResolver.openInputStream(uri)?.use { input ->
              BufferedOutputStream(FileOutputStream(outFile), 65536).use { output ->
                input.copyTo(output, 65536)
                output.flush()
              }
            }
            if (outFile.exists() && outFile.length() > 0L) {
              copied.add(outFile.absolutePath)
            }
          } catch (_: Throwable) {
          }
        }
        runOnUiThread {
          try {
            callback.success(copied)
          } catch (_: Throwable) {
          }
        }
      }
      return
    }
    super.onActivityResult(requestCode, resultCode, data)
  }

  private fun queryDisplayName(uri: Uri): String? {
    return try {
      contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
        if (c.moveToFirst()) c.getString(0) else null
      }
    } catch (_: Throwable) {
      null
    }
  }

  private fun handleExtractMotionPhoto(
    call: io.flutter.plugin.common.MethodCall,
    result: MethodChannel.Result,
  ) {
    val sourcePath = call.argument<String>("sourcePath")
    val outVideoPath = call.argument<String>("outVideoPath")
    if (sourcePath.isNullOrEmpty() || outVideoPath.isNullOrEmpty() || encodeExecutor.isShutdown) {
      result.success(null)
      return
    }
    encodeExecutor.execute {
      val info = try {
        MotionPhotoParser.extractMotionPhoto(sourcePath, outVideoPath)
      } catch (_: Throwable) {
        null
      }
      val map = info?.let {
        mapOf(
          "videoPath" to it.videoPath,
          "presentationTimestampUs" to it.presentationTimestampUs,
          "durationMs" to it.durationMs,
          "width" to it.width,
          "height" to it.height,
          "hasAudio" to it.hasAudio,
        )
      }
      runOnUiThread {
        try {
          result.success(map)
        } catch (_: Throwable) {
        }
      }
    }
  }

  private fun handleComposeCollageMotion(
    call: io.flutter.plugin.common.MethodCall,
    result: MethodChannel.Result,
  ) {
    val coverJpgPath = call.argument<String>("coverJpgPath")
    val basePngPath = call.argument<String>("basePngPath")
    val overlayPngPath = call.argument<String>("overlayPngPath")
    val outJpgPath = call.argument<String>("outJpgPath")
    val outputWidth = call.argument<Int>("outputWidth") ?: 0
    val outputHeight = call.argument<Int>("outputHeight") ?: 0
    val keepFirstAudio = call.argument<Boolean>("keepFirstAudio") ?: false
    val rawCells = call.argument<List<Map<String, Any?>>>("cells") ?: emptyList()

    if (coverJpgPath.isNullOrEmpty() || basePngPath.isNullOrEmpty() || outJpgPath.isNullOrEmpty() ||
      outputWidth <= 0 || outputHeight <= 0 || rawCells.isEmpty() || motionExecutor.isShutdown
    ) {
      result.success(false)
      return
    }

    val cells = rawCells.mapNotNull { m ->
      val vp = m["videoPath"] as? String ?: return@mapNotNull null
      MotionCellSpec(
        videoPath = vp,
        left = (m["left"] as? Number)?.toFloat() ?: 0f,
        top = (m["top"] as? Number)?.toFloat() ?: 0f,
        width = (m["width"] as? Number)?.toFloat() ?: 1f,
        height = (m["height"] as? Number)?.toFloat() ?: 1f,
        cropAlignX = (m["cropAlignX"] as? Number)?.toFloat() ?: 0f,
        cropAlignY = (m["cropAlignY"] as? Number)?.toFloat() ?: 0f,
        presentationTimestampUs = (m["presentationTimestampUs"] as? Number)?.toLong() ?: -1L,
        durationMs = (m["durationMs"] as? Number)?.toLong() ?: 0L,
        videoWidth = (m["videoWidth"] as? Number)?.toInt() ?: 0,
        videoHeight = (m["videoHeight"] as? Number)?.toInt() ?: 0,
        hasAudio = (m["hasAudio"] as? Boolean) ?: false,
      )
    }

    motionExecutor.execute {
      CollageMotionComposer.resetCancel()
      val cacheRoot = File(cacheDir, "GearLab").apply { mkdirs() }
      val tempMp4 = File(cacheRoot, "motion_out_${System.nanoTime()}.mp4")
      var ok = false
      try {
        val tsUs = CollageMotionComposer.composeCollageMotionVideo(
          context = applicationContext,
          outputWidth = outputWidth,
          outputHeight = outputHeight,
          basePngPath = basePngPath,
          overlayPngPath = overlayPngPath,
          cells = cells,
          keepFirstAudio = keepFirstAudio,
          outMp4Path = tempMp4.absolutePath,
        )
        if (tsUs != null && tempMp4.exists() && tempMp4.length() > 1024L) {
          ok = MotionPhotoMuxer.muxMotionPhoto(
            coverJpgPath = coverJpgPath,
            videoMp4Path = tempMp4.absolutePath,
            outJpgPath = outJpgPath,
            presentationTimestampUs = tsUs,
          )
        }
      } catch (_: Throwable) {
        ok = false
      } finally {
        try {
          tempMp4.delete()
        } catch (_: Throwable) {
        }
        runOnUiThread {
          try {
            result.success(ok)
          } catch (_: Throwable) {
          }
        }
      }
    }
  }

  private fun handleComposeSliceMotion(
    call: io.flutter.plugin.common.MethodCall,
    result: MethodChannel.Result,
  ) {
    val coverJpgPath = call.argument<String>("coverJpgPath")
    val videoPath = call.argument<String>("videoPath")
    val overlayPngPath = call.argument<String>("overlayPngPath")
    val outJpgPath = call.argument<String>("outJpgPath")
    val outputWidth = call.argument<Int>("outputWidth") ?: 0
    val outputHeight = call.argument<Int>("outputHeight") ?: 0
    val fullCanvasAspect = (call.argument<Number>("fullCanvasAspect"))?.toFloat() ?: 1f
    val cropAlignX = (call.argument<Number>("cropAlignX"))?.toFloat() ?: 0f
    val cropAlignY = (call.argument<Number>("cropAlignY"))?.toFloat() ?: 0f
    val col = call.argument<Int>("col") ?: 0
    val row = call.argument<Int>("row") ?: 0
    val cols = call.argument<Int>("cols") ?: 1
    val rows = call.argument<Int>("rows") ?: 1
    val keepAudio = call.argument<Boolean>("keepAudio") ?: false

    if (coverJpgPath.isNullOrEmpty() || videoPath.isNullOrEmpty() || outJpgPath.isNullOrEmpty() ||
      outputWidth <= 0 || outputHeight <= 0 || motionExecutor.isShutdown
    ) {
      result.success(false)
      return
    }

    motionExecutor.execute {
      CollageMotionComposer.resetCancel()
      val cacheRoot = File(cacheDir, "GearLab").apply { mkdirs() }
      val tempMp4 = File(cacheRoot, "motion_slice_${System.nanoTime()}.mp4")
      var ok = false
      try {
        val tsUs = CollageMotionComposer.composeSliceMotionVideo(
          context = applicationContext,
          videoPath = videoPath,
          outputWidth = outputWidth,
          outputHeight = outputHeight,
          fullCanvasAspect = fullCanvasAspect,
          cropAlignX = cropAlignX,
          cropAlignY = cropAlignY,
          col = col,
          row = row,
          cols = cols,
          rows = rows,
          overlayPngPath = overlayPngPath,
          keepAudio = keepAudio,
          outMp4Path = tempMp4.absolutePath,
        )
        if (tsUs != null && tempMp4.exists() && tempMp4.length() > 1024L) {
          ok = MotionPhotoMuxer.muxMotionPhoto(
            coverJpgPath = coverJpgPath,
            videoMp4Path = tempMp4.absolutePath,
            outJpgPath = outJpgPath,
            presentationTimestampUs = tsUs,
          )
        }
      } catch (_: Throwable) {
        ok = false
      } finally {
        try {
          tempMp4.delete()
        } catch (_: Throwable) {
        }
        runOnUiThread {
          try {
            result.success(ok)
          } catch (_: Throwable) {
          }
        }
      }
    }
  }

  private fun handleSaveMotionPhotoToGallery(
    call: io.flutter.plugin.common.MethodCall,
    result: MethodChannel.Result,
  ) {
    val path = call.argument<String>("path")
    val displayName = call.argument<String>("displayName")
    val album = call.argument<String>("album") ?: "GearLab"
    if (path.isNullOrEmpty() || displayName.isNullOrEmpty() || encodeExecutor.isShutdown) {
      result.success(false)
      return
    }
    encodeExecutor.execute {
      val ok = MotionPhotoMuxer.saveMotionPhotoToGallery(
        context = applicationContext,
        srcPath = path,
        displayName = displayName,
        album = album,
      )
      runOnUiThread {
        try {
          result.success(ok)
        } catch (_: Throwable) {
        }
      }
    }
  }

  private fun handleStartMotionPreview(
    call: io.flutter.plugin.common.MethodCall,
    result: MethodChannel.Result,
  ) {
    val paths = call.argument<List<String>>("videoPaths") ?: emptyList()
    val muted = call.argument<Boolean>("muted") ?: true
    val manager = previewManager
    if (manager == null || paths.isEmpty()) {
      result.success(mapOf("textures" to emptyMap<String, Long>(), "sizes" to emptyMap<String, List<Int>>()))
      return
    }
    try {
      manager.startAsync(paths, muted) { payload ->
        try {
          result.success(payload)
        } catch (_: Throwable) {
        }
      }
    } catch (_: Throwable) {
      result.success(mapOf("textures" to emptyMap<String, Long>(), "sizes" to emptyMap<String, List<Int>>()))
    }
  }

  private fun handleEncodeJpg(
    call: io.flutter.plugin.common.MethodCall,
    result: MethodChannel.Result,
  ) {
    val rawPath = call.argument<String>("rawPath")
    val width = call.argument<Int>("width") ?: 0
    val height = call.argument<Int>("height") ?: 0
    val quality = (call.argument<Int>("quality") ?: 90).coerceIn(1, 100)
    val path = call.argument<String>("path")
    if (rawPath.isNullOrEmpty() || path.isNullOrEmpty() || width <= 0 || height <= 0 || encodeExecutor.isShutdown) {
      result.success(false)
      return
    }
    encodeExecutor.execute {
      var ok = false
      var bitmap: Bitmap? = null
      try {
        val rawFile = File(rawPath)
        val expected = width.toLong() * height.toLong() * 4L
        if (rawFile.exists() && rawFile.length() >= expected) {
          bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
          val stripRows = 64
          val rowBytes = width * 4
          val byteBuf = ByteArray(rowBytes * stripRows)
          val argbBuf = IntArray(width * stripRows)
          BufferedInputStream(FileInputStream(rawFile), 65536).use { input ->
            var y = 0
            while (y < height) {
              val rows = minOf(stripRows, height - y)
              val need = rows * rowBytes
              var offset = 0
              while (offset < need) {
                val read = input.read(byteBuf, offset, need - offset)
                if (read <= 0) break
                offset += read
              }
              if (offset < need) {
                throw IllegalStateException("Unexpected EOF reading raw RGBA")
              }
              val pixelCount = rows * width
              var bi = 0
              for (i in 0 until pixelCount) {
                val r = byteBuf[bi].toInt() and 0xFF
                val g = byteBuf[bi + 1].toInt() and 0xFF
                val b = byteBuf[bi + 2].toInt() and 0xFF
                val a = byteBuf[bi + 3].toInt() and 0xFF
                argbBuf[i] = (a shl 24) or (r shl 16) or (g shl 8) or b
                bi += 4
              }
              bitmap.setPixels(argbBuf, 0, width, 0, y, width, rows)
              y += rows
            }
          }
          val outFile = File(path)
          outFile.parentFile?.mkdirs()
          FileOutputStream(outFile).use { stream ->
            ok = bitmap.compress(Bitmap.CompressFormat.JPEG, quality, stream)
            stream.flush()
          }
        }
      } catch (_: Throwable) {
        ok = false
      } finally {
        bitmap?.recycle()
        bitmap = null
        try {
          File(rawPath).delete()
        } catch (_: Throwable) {
        }
        runOnUiThread {
          try {
            result.success(ok)
          } catch (_: Throwable) {
          }
        }
      }
    }
  }

  override fun onPause() {
    val wasPlaying = previewManager?.isActive == true
    previewManager?.stopAll()
    if (wasPlaying) {
      try {
        platformChannel?.invokeMethod("onMotionPreviewCompleted", null)
      } catch (_: Throwable) {
      }
    }
    super.onPause()
  }

  override fun onDestroy() {
    previewManager?.shutdown()
    previewManager = null
    platformChannel = null
    CollageMotionComposer.cancelActive()
    motionExecutor.shutdown()
    encodeExecutor.shutdown()
    galleryExecutor.shutdown()
    super.onDestroy()
  }
}
