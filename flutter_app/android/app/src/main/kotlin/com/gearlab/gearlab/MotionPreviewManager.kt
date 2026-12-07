package com.gearlab.gearlab

import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper
import android.view.Surface
import io.flutter.view.TextureRegistry
import java.io.File
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicReference

/**
 * Manages lightweight hardware-decoded Motion Photo preview playback onto
 * Flutter SurfaceTextures via Android's built-in [MediaPlayer].
 *
 * Eliminates black-frame flash by preparing all players off the UI thread,
 * priming each SurfaceTexture until [MediaPlayer.MEDIA_INFO_VIDEO_RENDERING_START]
 * (pausing on frame 0 until every ready cell is primed), and only then
 * returning texture IDs to Flutter and starting synchronized playback.
 */
class MotionPreviewManager(
  private val textureRegistry: TextureRegistry,
  private val onAllCompleted: () -> Unit,
) {
  companion object {
    const val MAX_CONCURRENT_PLAYERS = 9
    private const val MAX_PREVIEW_DURATION_MS = 3500L
    private const val FIRST_FRAME_BARRIER_MS = 1800L
    private const val MULTI_PREVIEW_MAX_BUFFER_EDGE = 540
  }

  private data class Entry(
    val path: String,
    val textureEntry: TextureRegistry.SurfaceTextureEntry,
    val surface: Surface,
    val player: MediaPlayer,
    val width: Int,
    val height: Int,
    val primeSettled: AtomicBoolean = AtomicBoolean(false),
    val failed: AtomicBoolean = AtomicBoolean(false),
  )

  private val mainHandler = Handler(Looper.getMainLooper())
  private val prepExecutor = Executors.newSingleThreadExecutor()
  private val active = LinkedHashMap<String, Entry>()
  private val generation = AtomicInteger(0)
  private var timeoutRunnable: Runnable? = null

  val isActive: Boolean
    @Synchronized get() = active.isNotEmpty()

  /**
   * Prepares and primes all live preview videos off the UI thread, invoking
   * [onReady] on the main thread once every decoder has primed frame 0 (or
   * once [FIRST_FRAME_BARRIER_MS] elapses, keeping all non-errored decoders so
   * cold-start players still render cleanly).
   */
  fun startAsync(
    videoPaths: List<String>,
    muted: Boolean,
    onReady: (Map<String, Any>) -> Unit,
  ) {
    stopAll()
    val sessionGen = generation.incrementAndGet()
    val unique = videoPaths.distinct().take(MAX_CONCURRENT_PLAYERS).filter { File(it).exists() }
    if (unique.isEmpty() || prepExecutor.isShutdown) {
      mainHandler.post {
        onReady(mapOf("textures" to emptyMap<String, Long>(), "sizes" to emptyMap<String, List<Int>>()))
      }
      return
    }

    prepExecutor.execute {
      val preparedEntries = mutableListOf<Entry>()
      var maxDurationMs = 0L

      for (index in unique.indices) {
        if (generation.get() != sessionGen) break
        val path = unique[index]
        val texRef = AtomicReference<TextureRegistry.SurfaceTextureEntry?>(null)
        var surface: Surface? = null
        var player: MediaPlayer? = null
        try {
          // TextureRegistry creation must run on main thread. Guard against
          // late execution after latch timeout so no entry is ever leaked.
          val texLatch = CountDownLatch(1)
          val timedOut = AtomicBoolean(false)
          mainHandler.post {
            try {
              if (!timedOut.get() && generation.get() == sessionGen) {
                val entry = textureRegistry.createSurfaceTexture()
                if (timedOut.get() || generation.get() != sessionGen) {
                  try {
                    entry.release()
                  } catch (_: Throwable) {
                  }
                } else {
                  texRef.set(entry)
                }
              }
            } finally {
              texLatch.countDown()
            }
          }
          if (!texLatch.await(500L, TimeUnit.MILLISECONDS)) {
            timedOut.set(true)
          }
          val createdTex = texRef.get() ?: continue
          surface = Surface(createdTex.surfaceTexture())
          player = MediaPlayer().apply {
            setDataSource(path)
            setSurface(surface)
            isLooping = false
            // Mute during first-frame prime so audio does not glitch before sync start.
            setVolume(0.0f, 0.0f)
            prepare()
          }
          val w = player.videoWidth
          val h = player.videoHeight
          if (w > 0 && h > 0) {
            val longEdge = maxOf(w, h)
            val bufW: Int
            val bufH: Int
            if (unique.size > 4 && longEdge > MULTI_PREVIEW_MAX_BUFFER_EDGE) {
              val scale = MULTI_PREVIEW_MAX_BUFFER_EDGE.toFloat() / longEdge.toFloat()
              bufW = maxOf(2, ((w * scale).toInt() + 1) and 1.inv())
              bufH = maxOf(2, ((h * scale).toInt() + 1) and 1.inv())
            } else {
              bufW = w
              bufH = h
            }
            createdTex.surfaceTexture().setDefaultBufferSize(bufW, bufH)
          }
          val dur = player.duration.toLong()
          if (dur > maxDurationMs) maxDurationMs = dur
          preparedEntries.add(Entry(path, createdTex, surface, player, w, h))
        } catch (_: Throwable) {
          releaseOne(player, surface, texRef.get())
        }
      }

      if (generation.get() != sessionGen || preparedEntries.isEmpty()) {
        for (e in preparedEntries) releaseOne(e.player, e.surface, e.textureEntry)
        mainHandler.post {
          onReady(mapOf("textures" to emptyMap<String, Long>(), "sizes" to emptyMap<String, List<Int>>()))
        }
        return@execute
      }

      // Prime frame 0 onto every SurfaceTexture before exposing textures to Flutter.
      val primeLatch = CountDownLatch(preparedEntries.size)
      for (entry in preparedEntries) {
        entry.player.setOnInfoListener { mp, what, _ ->
          if (what == MediaPlayer.MEDIA_INFO_VIDEO_RENDERING_START) {
            if (entry.primeSettled.compareAndSet(false, true)) {
              try {
                if (mp.isPlaying) mp.pause()
              } catch (_: Throwable) {
              }
              primeLatch.countDown()
            }
          }
          false
        }
        entry.player.setOnErrorListener { _, _, _ ->
          entry.failed.set(true)
          if (entry.primeSettled.compareAndSet(false, true)) {
            primeLatch.countDown()
          }
          true
        }
        try {
          entry.player.start()
        } catch (_: Throwable) {
          entry.failed.set(true)
          if (entry.primeSettled.compareAndSet(false, true)) {
            primeLatch.countDown()
          }
        }
      }

      // Wait until all SurfaceTextures have received their real first frame
      // (returns immediately once every decoder is primed).
      primeLatch.await(FIRST_FRAME_BARRIER_MS, TimeUnit.MILLISECONDS)

      if (generation.get() != sessionGen) {
        for (e in preparedEntries) releaseOne(e.player, e.surface, e.textureEntry)
        mainHandler.post {
          onReady(mapOf("textures" to emptyMap<String, Long>(), "sizes" to emptyMap<String, List<Int>>()))
        }
        return@execute
      }

      // Keep all healthy prepared entries (only drop players that actually errored),
      // so cold-start decoders that slightly exceed the barrier still play cleanly.
      val finalEntries = preparedEntries.filter { !it.failed.get() }
      for (e in preparedEntries) {
        if (e.failed.get()) {
          releaseOne(e.player, e.surface, e.textureEntry)
        }
      }

      val textureIds = LinkedHashMap<String, Long>()
      val sizes = LinkedHashMap<String, List<Int>>()
      synchronized(this) {
        if (generation.get() != sessionGen) {
          for (e in finalEntries) releaseOne(e.player, e.surface, e.textureEntry)
          mainHandler.post {
            onReady(mapOf("textures" to emptyMap<String, Long>(), "sizes" to emptyMap<String, List<Int>>()))
          }
          return@execute
        }
        for (e in finalEntries) {
          active[e.path] = e
          textureIds[e.path] = e.textureEntry.id()
          if (e.width > 0 && e.height > 0) {
            sizes[e.path] = listOf(e.width, e.height)
          }
        }
      }

      val remaining = AtomicInteger(finalEntries.size)
      val finishSession = {
        if (generation.get() == sessionGen && isActive) {
          stopAll()
          onAllCompleted()
        }
      }

      for (idx in finalEntries.indices) {
        val entry = finalEntries[idx]
        val settled = AtomicBoolean(false)
        val onOneFinished = {
          if (settled.compareAndSet(false, true)) {
            if (remaining.decrementAndGet() <= 0) {
              mainHandler.post(finishSession)
            }
          }
        }
        entry.player.setOnInfoListener(null)
        entry.player.setOnCompletionListener { onOneFinished() }
        entry.player.setOnErrorListener { _, _, _ ->
          onOneFinished()
          true
        }
        val vol = if (!muted && idx == 0) 1.0f else 0.0f
        try {
          entry.player.setVolume(vol, vol)
        } catch (_: Throwable) {
        }
      }

      val capMs = if (maxDurationMs > 0L) {
        minOf(maxDurationMs + 450L, MAX_PREVIEW_DURATION_MS)
      } else {
        MAX_PREVIEW_DURATION_MS
      }

      mainHandler.post {
        if (generation.get() != sessionGen) {
          onReady(mapOf("textures" to emptyMap<String, Long>(), "sizes" to emptyMap<String, List<Int>>()))
          return@post
        }
        val watchdog = Runnable { finishSession() }
        timeoutRunnable = watchdog
        mainHandler.postDelayed(watchdog, capMs)

        // Start all primed players synchronously in one tight loop, then expose to Flutter.
        for (entry in finalEntries) {
          try {
            if (!entry.player.isPlaying) entry.player.start()
          } catch (_: Throwable) {
          }
        }
        onReady(
          mapOf(
            "textures" to textureIds,
            "sizes" to sizes,
          ),
        )
      }
    }
  }

  @Synchronized
  fun stopAll() {
    generation.incrementAndGet()
    timeoutRunnable?.let { mainHandler.removeCallbacks(it) }
    timeoutRunnable = null
    for (entry in active.values) {
      releaseOne(entry.player, entry.surface, entry.textureEntry)
    }
    active.clear()
  }

  fun shutdown() {
    stopAll()
    prepExecutor.shutdown()
  }

  private fun releaseOne(
    player: MediaPlayer?,
    surface: Surface?,
    textureEntry: TextureRegistry.SurfaceTextureEntry?,
  ) {
    try {
      if (player != null && player.isPlaying) player.stop()
    } catch (_: Throwable) {
    }
    try {
      player?.release()
    } catch (_: Throwable) {
    }
    try {
      surface?.release()
    } catch (_: Throwable) {
    }
    if (textureEntry != null) {
      // Flutter Android requires SurfaceTextureEntry.release() on the main thread.
      if (Looper.myLooper() == Looper.getMainLooper()) {
        try {
          textureEntry.release()
        } catch (_: Throwable) {
        }
      } else {
        mainHandler.post {
          try {
            textureEntry.release()
          } catch (_: Throwable) {
          }
        }
      }
    }
  }
}
