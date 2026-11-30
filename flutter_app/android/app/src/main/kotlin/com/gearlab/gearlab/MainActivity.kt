package com.gearlab.gearlab

import android.content.Intent
import android.graphics.Bitmap
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedInputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
  private val encodeExecutor = Executors.newSingleThreadExecutor()

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "gearlab/platform")
      .setMethodCallHandler { call, result ->
        if (call.method == "openUrl") {
          val url = call.arguments as? String
          if (url == null || (!url.startsWith("https://") && !url.startsWith("http://"))) {
            result.success(false)
            return@setMethodCallHandler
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
          return@setMethodCallHandler
        }
        if (call.method == "encodeJpgFromRawFile") {
          val rawPath = call.argument<String>("rawPath")
          val width = call.argument<Int>("width") ?: 0
          val height = call.argument<Int>("height") ?: 0
          val quality = (call.argument<Int>("quality") ?: 90).coerceIn(1, 100)
          val path = call.argument<String>("path")
          if (rawPath.isNullOrEmpty() || path.isNullOrEmpty() || width <= 0 || height <= 0 || encodeExecutor.isShutdown) {
            result.success(false)
            return@setMethodCallHandler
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
        } else {
          result.notImplemented()
        }
      }
  }

  override fun onDestroy() {
    encodeExecutor.shutdown()
    super.onDestroy()
  }
}
