package com.sun.pic_grid

import android.app.Activity
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.media.MediaPlayer
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.OpenableColumns
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer
import java.util.concurrent.Executors
import kotlin.math.min

class PhotoVideoAudioBridge(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    companion object {
        const val REQUEST_PICK_AUDIO = 42081
        const val REQUEST_PICK_VIDEO_AUDIO = 42082
        const val REQUEST_PICK_MUSIC_LIBRARY = 42083
    }

    private class NoAudioTrackException : Exception("Selected video does not contain an audio track.")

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
            "pickAudioFromVideo" -> handlePickAudioFromVideo(result)
            "pickAudioFromMusicLibrary" -> handlePickAudioFromMusicLibrary(result)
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
        launchPicker(intent, REQUEST_PICK_AUDIO, result)
    }

    private fun handlePickAudioFromVideo(result: MethodChannel.Result) {
        pendingPickResult?.success(null)
        pendingPickResult = result

        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "video/*"
        }
        launchPicker(intent, REQUEST_PICK_VIDEO_AUDIO, result)
    }

    private fun handlePickAudioFromMusicLibrary(result: MethodChannel.Result) {
        pendingPickResult?.success(null)
        pendingPickResult = result

        val musicIntent = Intent(Intent.ACTION_PICK, MediaStore.Audio.Media.EXTERNAL_CONTENT_URI)
        if (musicIntent.resolveActivity(activity.packageManager) != null) {
            launchPicker(musicIntent, REQUEST_PICK_MUSIC_LIBRARY, result)
            return
        }

        val fallback = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "audio/*"
        }
        launchPicker(fallback, REQUEST_PICK_MUSIC_LIBRARY, result)
    }

    private fun launchPicker(intent: Intent, requestCode: Int, result: MethodChannel.Result) {
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, requestCode)
        } catch (error: Throwable) {
            pendingPickResult = null
            result.error("PICKER_ERROR", error.message ?: "Unable to open picker.", null)
        }
    }

    fun handleActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (
            requestCode != REQUEST_PICK_AUDIO &&
            requestCode != REQUEST_PICK_VIDEO_AUDIO &&
            requestCode != REQUEST_PICK_MUSIC_LIBRARY
        ) {
            return false
        }

        val callback = pendingPickResult ?: return true
        pendingPickResult = null

        val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
        if (uri == null) {
            callback.success(null)
            return true
        }

        ioExecutor.execute {
            try {
                val resultPair = if (requestCode == REQUEST_PICK_VIDEO_AUDIO) {
                    extractAudioFromVideoUri(uri)
                } else {
                    copyUriToCache(uri)
                }
                mainHandler.post {
                    callback.success(
                        mapOf(
                            "path" to resultPair.first,
                            "name" to resultPair.second,
                        ),
                    )
                }
            } catch (_: NoAudioTrackException) {
                mainHandler.post {
                    callback.error(
                        "NO_AUDIO_TRACK",
                        "Selected video does not contain an audio track.",
                        null,
                    )
                }
            } catch (error: Throwable) {
                mainHandler.post {
                    callback.error(
                        "COPY_FAILED",
                        error.message ?: "Failed to read media file.",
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

    private fun extractAudioFromVideoUri(uri: Uri): Pair<String, String> {
        val rawName = queryDisplayName(uri) ?: "video"
        val baseName = rawName.substringBeforeLast('.', rawName).ifEmpty { "video" }
        val displayName = "$baseName.m4a"
        val outFile = File(
            activity.cacheDir,
            "pic_grid_audio_${System.currentTimeMillis()}.m4a",
        )
        if (outFile.exists()) outFile.delete()

        val pfd = activity.contentResolver.openFileDescriptor(uri, "r")
            ?: throw IllegalStateException("Unable to open selected video.")

        val extractor = MediaExtractor()
        try {
            pfd.use { descriptor ->
                extractor.setDataSource(descriptor.fileDescriptor)
                var audioTrackIndex = -1
                var audioFormat: MediaFormat? = null
                for (i in 0 until extractor.trackCount) {
                    val fmt = extractor.getTrackFormat(i)
                    val mime = fmt.getString(MediaFormat.KEY_MIME) ?: continue
                    if (mime.startsWith("audio/")) {
                        audioTrackIndex = i
                        audioFormat = fmt
                        break
                    }
                }
                if (audioTrackIndex < 0 || audioFormat == null) {
                    throw NoAudioTrackException()
                }

                extractor.selectTrack(audioTrackIndex)
                val mime = audioFormat.getString(MediaFormat.KEY_MIME)!!
                if (mime == MediaFormat.MIMETYPE_AUDIO_AAC) {
                    copyAudioTrackToM4a(extractor, audioFormat, outFile)
                } else {
                    transcodeAudioTrackToM4a(extractor, audioFormat, outFile)
                }
            }
        } catch (error: Throwable) {
            outFile.delete()
            throw error
        } finally {
            try {
                extractor.release()
            } catch (_: Throwable) {
            }
        }

        return Pair(outFile.absolutePath, displayName)
    }

    private fun copyAudioTrackToM4a(
        extractor: MediaExtractor,
        audioFormat: MediaFormat,
        outFile: File,
    ) {
        var muxer: MediaMuxer? = null
        var started = false
        try {
            muxer = MediaMuxer(outFile.absolutePath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            val trackIndex = muxer.addTrack(audioFormat)
            muxer.start()
            started = true

            val buffer = ByteBuffer.allocateDirect(256 * 1024)
            val info = MediaCodec.BufferInfo()
            while (true) {
                buffer.clear()
                val sampleSize = extractor.readSampleData(buffer, 0)
                if (sampleSize < 0) break
                info.offset = 0
                info.size = sampleSize
                info.presentationTimeUs = extractor.sampleTime.coerceAtLeast(0L)
                info.flags = if ((extractor.sampleFlags and MediaExtractor.SAMPLE_FLAG_SYNC) != 0) {
                    MediaCodec.BUFFER_FLAG_KEY_FRAME
                } else {
                    0
                }
                muxer.writeSampleData(trackIndex, buffer, info)
                extractor.advance()
            }
        } finally {
            try {
                if (started) muxer?.stop()
            } catch (_: Throwable) {
            }
            try {
                muxer?.release()
            } catch (_: Throwable) {
            }
        }
    }

    private fun transcodeAudioTrackToM4a(
        extractor: MediaExtractor,
        sourceFormat: MediaFormat,
        outFile: File,
    ) {
        val mime = sourceFormat.getString(MediaFormat.KEY_MIME)!!
        var sampleRate = if (sourceFormat.containsKey(MediaFormat.KEY_SAMPLE_RATE)) {
            sourceFormat.getInteger(MediaFormat.KEY_SAMPLE_RATE)
        } else {
            44100
        }
        var channelCount = if (sourceFormat.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) {
            sourceFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
        } else {
            2
        }

        var decoder: MediaCodec? = null
        var encoder: MediaCodec? = null
        var muxer: MediaMuxer? = null
        var muxerStarted = false

        try {
            decoder = MediaCodec.createDecoderByType(mime)
            decoder.configure(sourceFormat, null, null, 0)
            decoder.start()

            muxer = MediaMuxer(outFile.absolutePath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            var muxerTrackIndex = -1

            val decInfo = MediaCodec.BufferInfo()
            val encInfo = MediaCodec.BufferInfo()
            var totalFramesEncoded = 0L

            fun ensureEncoder() {
                if (encoder != null) return
                val encFormat = MediaFormat.createAudioFormat(
                    MediaFormat.MIMETYPE_AUDIO_AAC,
                    sampleRate,
                    channelCount,
                ).apply {
                    setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
                    setInteger(MediaFormat.KEY_BIT_RATE, 128_000)
                    setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 65536)
                }
                encoder = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC).also {
                    it.configure(encFormat, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
                    it.start()
                }
            }

            fun drainEncoder(waitForEos: Boolean) {
                val activeEncoder = encoder ?: return
                val activeMuxer = muxer
                var retries = 0
                while (true) {
                    val outIdx = activeEncoder.dequeueOutputBuffer(encInfo, 5_000L)
                    when {
                        outIdx == MediaCodec.INFO_TRY_AGAIN_LATER -> {
                            if (!waitForEos) break
                            retries++
                            if (retries > 400) break
                        }
                        outIdx == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                            if (!muxerStarted) {
                                muxerTrackIndex = activeMuxer.addTrack(activeEncoder.outputFormat)
                                activeMuxer.start()
                                muxerStarted = true
                            }
                        }
                        outIdx >= 0 -> {
                            val buf = activeEncoder.getOutputBuffer(outIdx)
                            if (buf != null) {
                                val isConfig =
                                    (encInfo.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG) != 0
                                if (!isConfig && encInfo.size > 0 && muxerStarted) {
                                    buf.position(encInfo.offset)
                                    buf.limit(encInfo.offset + encInfo.size)
                                    activeMuxer.writeSampleData(muxerTrackIndex, buf, encInfo)
                                }
                            }
                            activeEncoder.releaseOutputBuffer(outIdx, false)
                            if ((encInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) break
                        }
                    }
                }
            }

            fun feedPcm(bytes: ByteArray) {
                ensureEncoder()
                val activeEncoder = encoder ?: return
                val bytesPerFrame = channelCount * 2
                var offset = 0
                while (offset < bytes.size) {
                    drainEncoder(waitForEos = false)
                    val inIdx = activeEncoder.dequeueInputBuffer(10_000L)
                    if (inIdx < 0) continue
                    val inBuf = activeEncoder.getInputBuffer(inIdx) ?: continue
                    inBuf.clear()
                    val chunk = min(inBuf.capacity(), bytes.size - offset)
                    val aligned = (chunk / bytesPerFrame) * bytesPerFrame
                    if (aligned <= 0) break
                    inBuf.put(bytes, offset, aligned)
                    val ptsUs = (totalFramesEncoded * 1_000_000L) / sampleRate
                    activeEncoder.queueInputBuffer(inIdx, 0, aligned, ptsUs, 0)
                    totalFramesEncoded += aligned / bytesPerFrame
                    offset += aligned
                }
            }

            var inputDone = false
            var outputDone = false
            while (!outputDone) {
                if (!inputDone) {
                    val inIdx = decoder.dequeueInputBuffer(5_000L)
                    if (inIdx >= 0) {
                        val inBuf = decoder.getInputBuffer(inIdx)
                        if (inBuf != null) {
                            val sampleSize = extractor.readSampleData(inBuf, 0)
                            if (sampleSize < 0) {
                                decoder.queueInputBuffer(
                                    inIdx,
                                    0,
                                    0,
                                    0L,
                                    MediaCodec.BUFFER_FLAG_END_OF_STREAM,
                                )
                                inputDone = true
                            } else {
                                decoder.queueInputBuffer(
                                    inIdx,
                                    0,
                                    sampleSize,
                                    extractor.sampleTime.coerceAtLeast(0L),
                                    0,
                                )
                                extractor.advance()
                            }
                        }
                    }
                }

                val outIdx = decoder.dequeueOutputBuffer(decInfo, 5_000L)
                when {
                    outIdx == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        val outFmt = decoder.outputFormat
                        if (encoder == null) {
                            if (outFmt.containsKey(MediaFormat.KEY_SAMPLE_RATE)) {
                                sampleRate = outFmt.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                            }
                            if (outFmt.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) {
                                channelCount = outFmt.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                            }
                        }
                    }
                    outIdx >= 0 -> {
                        val outBuf = decoder.getOutputBuffer(outIdx)
                        if (outBuf != null && decInfo.size > 0) {
                            val pcm = ByteArray(decInfo.size)
                            outBuf.position(decInfo.offset)
                            outBuf.get(pcm)
                            feedPcm(pcm)
                        }
                        decoder.releaseOutputBuffer(outIdx, false)
                        if ((decInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                            outputDone = true
                        }
                    }
                }
            }

            val activeEncoder = encoder
            if (activeEncoder != null) {
                for (attempt in 0 until 200) {
                    drainEncoder(waitForEos = false)
                    val inIdx = activeEncoder.dequeueInputBuffer(10_000L)
                    if (inIdx >= 0) {
                        val endPts = (totalFramesEncoded * 1_000_000L) / sampleRate
                        activeEncoder.queueInputBuffer(
                            inIdx,
                            0,
                            0,
                            endPts,
                            MediaCodec.BUFFER_FLAG_END_OF_STREAM,
                        )
                        drainEncoder(waitForEos = true)
                        break
                    }
                }
            }
        } finally {
            try {
                decoder?.stop()
            } catch (_: Throwable) {
            }
            try {
                decoder?.release()
            } catch (_: Throwable) {
            }
            try {
                encoder?.stop()
            } catch (_: Throwable) {
            }
            try {
                encoder?.release()
            } catch (_: Throwable) {
            }
            try {
                if (muxerStarted) muxer?.stop()
            } catch (_: Throwable) {
            }
            try {
                muxer?.release()
            } catch (_: Throwable) {
            }
        }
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
