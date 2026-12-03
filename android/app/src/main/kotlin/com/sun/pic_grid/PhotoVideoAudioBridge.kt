package com.sun.pic_grid

import android.app.Activity
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class PhotoVideoAudioBridge(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    companion object {
        const val REQUEST_PICK_AUDIO = 42081
    }

    private val channel = MethodChannel(messenger, "com.sun.pic_grid/video_audio")
    private val mainHandler = Handler(Looper.getMainLooper())
    private val ioExecutor = Executors.newSingleThreadExecutor()

    private var mediaPlayer: MediaPlayer? = null
    private var pendingPickResult: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pickAudioFile" -> handlePickAudioFile(result)
            "prepareAudio" -> handlePrepareAudio(call, result)
            "playAudio" -> handlePlayAudio(call, result)
            "pauseAudio" -> {
                try {
                    if (mediaPlayer?.isPlaying == true) {
                        mediaPlayer?.pause()
                    }
                } catch (_: Throwable) {
                }
                result.success(null)
            }
            "seekAudio" -> handleSeekAudio(call, result)
            "stopAudio" -> {
                releasePlayer()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun handlePickAudioFile(result: MethodChannel.Result) {
        pendingPickResult?.success(null)
        pendingPickResult = result

        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "audio/*"
        }
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, REQUEST_PICK_AUDIO)
        } catch (error: Throwable) {
            pendingPickResult = null
            result.error("PICKER_ERROR", error.message ?: "Unable to open audio picker.", null)
        }
    }

    fun handleActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_PICK_AUDIO) return false
        val callback = pendingPickResult ?: return true
        pendingPickResult = null

        val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
        if (uri == null) {
            callback.success(null)
            return true
        }

        ioExecutor.execute {
            try {
                val copied = copyUriToCache(uri)
                mainHandler.post {
                    callback.success(
                        mapOf(
                            "path" to copied.first,
                            "name" to copied.second,
                        ),
                    )
                }
            } catch (error: Throwable) {
                mainHandler.post {
                    callback.error(
                        "COPY_FAILED",
                        error.message ?: "Failed to read audio file.",
                        null,
                    )
                }
            }
        }
        return true
    }

    private fun copyUriToCache(uri: Uri): Pair<String, String> {
        val resolver = activity.contentResolver
        val displayName = queryDisplayName(uri) ?: "music.mp3"
        val dotIndex = displayName.lastIndexOf('.')
        val ext = if (dotIndex > 0 && dotIndex < displayName.length - 1) {
            displayName.substring(dotIndex).lowercase()
        } else {
            ".mp3"
        }

        val outFile = File(
            activity.cacheDir,
            "pic_grid_audio_${System.currentTimeMillis()}$ext",
        )
        resolver.openInputStream(uri)?.use { input ->
            outFile.outputStream().use { output ->
                input.copyTo(output)
            }
        } ?: throw IllegalStateException("Unable to open selected audio stream.")

        return Pair(outFile.absolutePath, displayName)
    }

    private fun queryDisplayName(uri: Uri): String? {
        activity.contentResolver.query(
            uri,
            arrayOf(OpenableColumns.DISPLAY_NAME),
            null,
            null,
            null,
        )?.use { cursor ->
            if (cursor.moveToFirst()) {
                val index = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (index >= 0) return cursor.getString(index)
            }
        }
        return uri.lastPathSegment
    }

    private fun handlePrepareAudio(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("path")
        if (path.isNullOrEmpty()) {
            result.error("INVALID_ARGS", "Audio path is required.", null)
            return
        }

        releasePlayer()
        try {
            val player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build(),
                )
                setDataSource(path)
                isLooping = true
                prepare()
            }
            mediaPlayer = player
            result.success(null)
        } catch (error: Throwable) {
            releasePlayer()
            result.error("AUDIO_PREPARE_FAILED", error.message ?: "Failed to load audio.", null)
        }
    }

    private fun handlePlayAudio(call: MethodCall, result: MethodChannel.Result) {
        val player = mediaPlayer
        if (player == null) {
            result.success(null)
            return
        }
        val positionMs = call.argument<Int>("positionMs")
        try {
            if (positionMs != null) {
                seekPlayer(player, positionMs)
            }
            if (!player.isPlaying) {
                player.start()
            }
        } catch (_: Throwable) {
        }
        result.success(null)
    }

    private fun handleSeekAudio(call: MethodCall, result: MethodChannel.Result) {
        val player = mediaPlayer
        val positionMs = call.argument<Int>("positionMs")
        if (player != null && positionMs != null) {
            try {
                seekPlayer(player, positionMs)
            } catch (_: Throwable) {
            }
        }
        result.success(null)
    }

    private fun seekPlayer(player: MediaPlayer, positionMs: Int) {
        val duration = player.duration
        if (duration > 0) {
            val wrapped = (positionMs.coerceAtLeast(0)) % duration
            player.seekTo(wrapped)
        }
    }

    fun releasePlayer() {
        try {
            mediaPlayer?.stop()
        } catch (_: Throwable) {
        }
        try {
            mediaPlayer?.release()
        } catch (_: Throwable) {
        }
        mediaPlayer = null
    }
}
