package com.gearlab.gearlab

import android.content.ContentResolver
import android.content.ContentUris
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import android.util.LruCache
import android.util.Size
import java.io.BufferedOutputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Direct MediaStore gallery reader for Android. Reads original image bytes
 * directly from [MediaStore.Images.Media] so camera EXIF (Make, Model,
 * ExposureTime, FNumber, ISO, LensModel) and embedded Motion Photo MP4 tracks
 * stay intact even on OEMs whose system Photo Picker strips shooting metadata.
 */
object AndroidGalleryStore {
  private const val THUMB_CACHE_MAX_BYTES = 16 * 1024 * 1024 // 16 MB
  private const val PREVIEW_CACHE_MAX_BYTES = 20 * 1024 * 1024 // 20 MB
  private const val MOTION_FLAG_CACHE_MAX_ENTRIES = 16_384
  private const val MOTION_PROBE_HEADER_BYTES = 32 * 1024
  private const val MOTION_MIN_FILE_BYTES = 1_200_000L

  private val thumbCache = object : LruCache<String, ByteArray>(THUMB_CACHE_MAX_BYTES) {
    override fun sizeOf(key: String, value: ByteArray): Int = value.size
  }

  private val previewCache = object : LruCache<String, ByteArray>(PREVIEW_CACHE_MAX_BYTES) {
    override fun sizeOf(key: String, value: ByteArray): Int = value.size
  }

  // Bounded LRU cache of mediaKey ("id:modified:size") -> isMotionPhoto.
  // Thread-safe via android.util.LruCache; avoids O(N^2) disk re-probing across pages.
  private val motionFlagCache = LruCache<String, Boolean>(MOTION_FLAG_CACHE_MAX_ENTRIES)

  private val cancelCopyFlag = AtomicBoolean(false)

  fun cancelActiveCopy() {
    cancelCopyFlag.set(true)
  }

  fun listAlbums(resolver: ContentResolver): List<Map<String, Any>> {
    val projection = arrayOf(
      MediaStore.Images.Media.BUCKET_ID,
      MediaStore.Images.Media.BUCKET_DISPLAY_NAME,
    )
    val counts = LinkedHashMap<String, Int>()
    val names = HashMap<String, String>()
    resolver.query(
      MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
      projection,
      null,
      null,
      "${MediaStore.Images.Media.DATE_MODIFIED} DESC",
    )?.use { cursor ->
      val bucketIdCol = cursor.getColumnIndex(MediaStore.Images.Media.BUCKET_ID)
      val bucketNameCol = cursor.getColumnIndex(MediaStore.Images.Media.BUCKET_DISPLAY_NAME)
      if (bucketIdCol < 0) return emptyList()
      while (cursor.moveToNext()) {
        val id = cursor.getString(bucketIdCol) ?: continue
        val name = if (bucketNameCol >= 0) cursor.getString(bucketNameCol) else null
        counts[id] = (counts[id] ?: 0) + 1
        if (!names.containsKey(id)) {
          names[id] = name?.takeIf { it.isNotBlank() } ?: id
        }
      }
    }
    return counts.entries
      .sortedByDescending { it.value }
      .map { (id, count) ->
        mapOf(
          "id" to id,
          "name" to (names[id] ?: id),
          "count" to count,
        )
      }
  }

  fun listAssets(
    resolver: ContentResolver,
    bucketId: String?,
    offset: Int,
    limit: Int,
    motionOnly: Boolean = false,
    sortBy: String = "added",
  ): List<Map<String, Any>> {
    val safeOffset = offset.coerceAtLeast(0)
    val safeLimit = limit.coerceIn(1, 300)
    val projection = arrayOf(
      MediaStore.Images.Media._ID,
      MediaStore.Images.Media.DISPLAY_NAME,
      MediaStore.Images.Media.WIDTH,
      MediaStore.Images.Media.HEIGHT,
      MediaStore.Images.Media.SIZE,
      MediaStore.Images.Media.DATE_MODIFIED,
      MediaStore.Images.Media.MIME_TYPE,
    )
    val selection = if (!bucketId.isNullOrEmpty()) {
      "${MediaStore.Images.Media.BUCKET_ID} = ?"
    } else {
      null
    }
    val selectionArgs = if (!bucketId.isNullOrEmpty()) arrayOf(bucketId) else null

    val sqlSortOrder = if (sortBy == "taken") {
      "${MediaStore.Images.Media.DATE_TAKEN} DESC, " +
        "${MediaStore.Images.Media.DATE_ADDED} DESC, " +
        "${MediaStore.Images.Media._ID} DESC"
    } else {
      "${MediaStore.Images.Media.DATE_ADDED} DESC, " +
        "${MediaStore.Images.Media.DATE_MODIFIED} DESC, " +
        "${MediaStore.Images.Media._ID} DESC"
    }

    val cursor = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
      val args = Bundle().apply {
        if (selection != null) {
          putString(ContentResolver.QUERY_ARG_SQL_SELECTION, selection)
          putStringArray(ContentResolver.QUERY_ARG_SQL_SELECTION_ARGS, selectionArgs)
        }
        putString(ContentResolver.QUERY_ARG_SQL_SORT_ORDER, sqlSortOrder)
        if (!motionOnly) {
          putInt(ContentResolver.QUERY_ARG_OFFSET, safeOffset)
          putInt(ContentResolver.QUERY_ARG_LIMIT, safeLimit)
        }
      }
      resolver.query(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, projection, args, null)
    } else {
      resolver.query(
        MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
        projection,
        selection,
        selectionArgs,
        sqlSortOrder,
      )
    }

    val results = ArrayList<Map<String, Any>>(safeLimit)
    cursor?.use { c ->
      val idCol = c.getColumnIndex(MediaStore.Images.Media._ID)
      val nameCol = c.getColumnIndex(MediaStore.Images.Media.DISPLAY_NAME)
      val widthCol = c.getColumnIndex(MediaStore.Images.Media.WIDTH)
      val heightCol = c.getColumnIndex(MediaStore.Images.Media.HEIGHT)
      val sizeCol = c.getColumnIndex(MediaStore.Images.Media.SIZE)
      val modCol = c.getColumnIndex(MediaStore.Images.Media.DATE_MODIFIED)
      val mimeCol = c.getColumnIndex(MediaStore.Images.Media.MIME_TYPE)
      if (idCol < 0) return emptyList()

      if (!motionOnly && Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
        if (safeOffset > 0 && !c.moveToPosition(safeOffset - 1)) {
          return emptyList()
        }
      }

      var matchedCount = 0
      while (c.moveToNext() && results.size < safeLimit) {
        val id = c.getLong(idCol)
        val name = if (nameCol >= 0) c.getString(nameCol) ?: "photo_$id.jpg" else "photo_$id.jpg"
        val size = if (sizeCol >= 0) c.getLong(sizeCol) else 0L
        val modified = if (modCol >= 0) c.getLong(modCol) else 0L
        val mime = if (mimeCol >= 0) c.getString(mimeCol) ?: "" else ""

        val isMotion = detectMotionPhotoFast(
          resolver = resolver,
          mediaId = id,
          displayName = name,
          mimeType = mime,
          size = size,
          modified = modified,
        )
        if (motionOnly) {
          if (!isMotion) continue
          matchedCount += 1
          if (matchedCount <= safeOffset) continue
        }

        val width = if (widthCol >= 0) c.getInt(widthCol) else 0
        val height = if (heightCol >= 0) c.getInt(heightCol) else 0
        results.add(
          mapOf(
            "id" to id.toString(),
            "name" to name,
            "width" to width,
            "height" to height,
            "size" to size,
            "dateModified" to modified,
            "isMotionPhoto" to isMotion,
          ),
        )
      }
    }
    return results
  }

  fun loadThumbnail(resolver: ContentResolver, mediaId: Long, sizePx: Int): ByteArray? {
    val safeSize = sizePx.coerceIn(96, 512)
    val cacheKey = "${mediaId}_$safeSize"
    thumbCache.get(cacheKey)?.let { return it }

    val uri = ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, mediaId)
    val bitmap: Bitmap? = try {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
        resolver.loadThumbnail(uri, Size(safeSize, safeSize), null)
      } else {
        @Suppress("DEPRECATION")
        MediaStore.Images.Thumbnails.getThumbnail(
          resolver,
          mediaId,
          MediaStore.Images.Thumbnails.MINI_KIND,
          null,
        )
      }
    } catch (_: Throwable) {
      null
    }
    if (bitmap == null) return null
    return try {
      val out = ByteArrayOutputStream(16 * 1024)
      val ok = bitmap.compress(Bitmap.CompressFormat.JPEG, 82, out)
      if (!ok) null else out.toByteArray().also { thumbCache.put(cacheKey, it) }
    } catch (_: Throwable) {
      null
    } finally {
      bitmap.recycle()
    }
  }

  fun loadPreview(resolver: ContentResolver, mediaId: Long, maxEdge: Int): ByteArray? {
    val safeMax = maxEdge.coerceIn(512, 2560)
    val cacheKey = "${mediaId}_$safeMax"
    previewCache.get(cacheKey)?.let { return it }

    val uri = ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, mediaId)
    val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
    try {
      resolver.openInputStream(uri)?.use { input ->
        BitmapFactory.decodeStream(input, null, bounds)
      }
    } catch (_: Throwable) {
      return null
    }
    if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null

    var sample = 1
    val longest = maxOf(bounds.outWidth, bounds.outHeight)
    while (longest / (sample * 2) >= safeMax) {
      sample *= 2
    }

    val orientation = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
      try {
        resolver.openInputStream(uri)?.use { input ->
          ExifInterface(input).getAttributeInt(
            ExifInterface.TAG_ORIENTATION,
            ExifInterface.ORIENTATION_NORMAL,
          )
        } ?: ExifInterface.ORIENTATION_NORMAL
      } catch (_: Throwable) {
        ExifInterface.ORIENTATION_NORMAL
      }
    } else {
      ExifInterface.ORIENTATION_NORMAL
    }

    val decodeOpts = BitmapFactory.Options().apply {
      inSampleSize = sample
      inPreferredConfig = Bitmap.Config.ARGB_8888
    }
    var decoded: Bitmap? = try {
      resolver.openInputStream(uri)?.use { input ->
        BitmapFactory.decodeStream(input, null, decodeOpts)
      }
    } catch (_: Throwable) {
      null
    }
    if (decoded == null) return null

    var oriented: Bitmap = decoded
    try {
      val matrix = orientationMatrix(orientation)
      if (matrix != null) {
        oriented = Bitmap.createBitmap(
          decoded,
          0,
          0,
          decoded.width,
          decoded.height,
          matrix,
          true,
        )
        if (oriented !== decoded) {
          decoded.recycle()
          decoded = null
        }
      }
      val out = ByteArrayOutputStream(96 * 1024)
      val ok = oriented.compress(Bitmap.CompressFormat.JPEG, 88, out)
      return if (!ok) null else out.toByteArray().also { previewCache.put(cacheKey, it) }
    } catch (_: Throwable) {
      return null
    } finally {
      oriented.recycle()
      decoded?.recycle()
    }
  }

  private fun orientationMatrix(orientation: Int): Matrix? {
    val m = Matrix()
    when (orientation) {
      ExifInterface.ORIENTATION_ROTATE_90 -> m.postRotate(90f)
      ExifInterface.ORIENTATION_ROTATE_180 -> m.postRotate(180f)
      ExifInterface.ORIENTATION_ROTATE_270 -> m.postRotate(270f)
      ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> m.preScale(-1f, 1f)
      ExifInterface.ORIENTATION_FLIP_VERTICAL -> m.preScale(1f, -1f)
      ExifInterface.ORIENTATION_TRANSPOSE -> {
        m.postRotate(90f)
        m.preScale(-1f, 1f)
      }
      ExifInterface.ORIENTATION_TRANSVERSE -> {
        m.postRotate(270f)
        m.preScale(-1f, 1f)
      }
      else -> return null
    }
    return m
  }

  fun extractMotionPreviewVideo(
    resolver: ContentResolver,
    cacheDir: File,
    mediaId: Long,
  ): String? {
    val targetDir = File(cacheDir, "picked_media").apply { mkdirs() }
    val outVideo = File(targetDir, "motion_preview_$mediaId.mp4")
    if (outVideo.exists() && outVideo.length() > 1024L) {
      return outVideo.absolutePath
    }
    val tmpSrc = File(targetDir, ".gearlab_motion_src_${mediaId}_${System.nanoTime()}.tmp")
    return try {
      val uri = ContentUris.withAppendedId(
        MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
        mediaId,
      )
      var copied = false
      resolver.openInputStream(uri)?.use { input ->
        BufferedOutputStream(FileOutputStream(tmpSrc), 65536).use { output ->
          input.copyTo(output, 65536)
          output.flush()
          copied = true
        }
      }
      if (!copied || !tmpSrc.exists() || tmpSrc.length() < 1024L) {
        null
      } else {
        val info = MotionPhotoParser.extractMotionPhoto(
          tmpSrc.absolutePath,
          outVideo.absolutePath,
        )
        info?.videoPath
      }
    } catch (_: Throwable) {
      null
    } finally {
      try {
        if (tmpSrc.exists()) tmpSrc.delete()
      } catch (_: Throwable) {
      }
    }
  }

  fun copyAssetsToCache(
    resolver: ContentResolver,
    cacheDir: File,
    assets: List<Pair<Long, String>>,
  ): List<String> {
    if (assets.isEmpty()) return emptyList()
    cancelCopyFlag.set(false)
    val uriItems = assets.map { (mediaId, rawName) ->
      ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, mediaId) to rawName
    }
    return copyUrisToCache(resolver, cacheDir, uriItems, cancellable = true)
  }

  fun copyUrisToCache(
    resolver: ContentResolver,
    cacheDir: File,
    items: List<Pair<Uri, String>>,
    cancellable: Boolean = false,
  ): List<String> {
    if (items.isEmpty()) return emptyList()
    val targetDir = File(cacheDir, "picked_media").apply { mkdirs() }
    val stamp = System.currentTimeMillis()
    val copied = ArrayList<String>(items.size)
    val createdDirs = ArrayList<File>(items.size)
    for ((index, pair) in items.withIndex()) {
      if (cancellable && cancelCopyFlag.get()) {
        for (dir in createdDirs) {
          try {
            dir.deleteRecursively()
          } catch (_: Throwable) {
          }
        }
        return emptyList()
      }
      val (uri, rawName) = pair
      try {
        val safeName = rawName
          .ifBlank { "photo_${stamp}_$index.jpg" }
          .replace(Regex("[^A-Za-z0-9._-]"), "_")
        val itemDir = File(targetDir, "pick_${stamp}_$index").apply { mkdirs() }
        createdDirs.add(itemDir)
        val outFile = File(itemDir, safeName)
        resolver.openInputStream(uri)?.use { input ->
          BufferedOutputStream(FileOutputStream(outFile), 65536).use { output ->
            val buf = ByteArray(65536)
            while (true) {
              if (cancellable && cancelCopyFlag.get()) break
              val read = input.read(buf)
              if (read <= 0) break
              output.write(buf, 0, read)
            }
            output.flush()
          }
        }
        if (cancellable && cancelCopyFlag.get()) {
          for (dir in createdDirs) {
            try {
              dir.deleteRecursively()
            } catch (_: Throwable) {
            }
          }
          return emptyList()
        }
        if (outFile.exists() && outFile.length() > 0L) {
          copied.add(outFile.absolutePath)
        }
      } catch (_: Throwable) {
      }
    }
    return copied
  }

  private fun detectMotionPhotoFast(
    resolver: ContentResolver,
    mediaId: Long,
    displayName: String,
    mimeType: String,
    size: Long,
    modified: Long,
  ): Boolean {
    val upper = displayName.uppercase()
    if (upper.startsWith("MVIMG_") ||
      upper.startsWith("MICRO_") ||
      upper.endsWith("_MP.JPG") ||
      upper.endsWith("_MP.JPEG")
    ) {
      return true
    }
    val isJpeg = mimeType.equals("image/jpeg", ignoreCase = true) ||
      upper.endsWith(".JPG") ||
      upper.endsWith(".JPEG")
    if (!isJpeg || size < MOTION_MIN_FILE_BYTES) return false

    val key = "$mediaId:$modified:$size"
    motionFlagCache.get(key)?.let { return it }

    val detected = try {
      val uri = ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, mediaId)
      val buf = ByteArray(MOTION_PROBE_HEADER_BYTES)
      var readTotal = 0
      resolver.openInputStream(uri)?.use { input ->
        while (readTotal < buf.size) {
          val n = input.read(buf, readTotal, buf.size - readTotal)
          if (n <= 0) break
          readTotal += n
        }
      }
      if (readTotal <= 64) {
        false
      } else {
        val headerText = String(buf, 0, readTotal, Charsets.ISO_8859_1)
        headerText.contains("GCamera:MotionPhoto=\"1\"") ||
          headerText.contains("GCamera:MicroVideo=\"1\"") ||
          headerText.contains("Camera:MotionPhoto=\"1\"") ||
          headerText.contains("MotionPhoto>1<") ||
          headerText.contains("MicroVideo>1<")
      }
    } catch (_: Throwable) {
      false
    }
    motionFlagCache.put(key, detected)
    return detected
  }
}
