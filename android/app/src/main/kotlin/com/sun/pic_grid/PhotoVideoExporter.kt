package com.sun.pic_grid

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.RectF
import android.media.ExifInterface
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.Executors
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

class PhotoVideoExporter(
    private val context: Context,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private data class ClipSpec(
        val path: String,
        val animation: String,
        val durationMs: Int,
        val transitionMs: Int,
    )

    private data class FrameTransform(
        val dxFraction: Float,
        val dyFraction: Float,
        val scale: Float,
        val alpha: Float,
    ) {
        companion object {
            val RESTING = FrameTransform(0f, 0f, 1f, 1f)

            fun evaluate(animation: String, rawProgress: Float): FrameTransform {
                val t = rawProgress.coerceIn(0f, 1f)
                if (t >= 1f) return RESTING

                val inv = 1f - t
                val eased = 1f - inv * inv * inv
                val remaining = 1f - eased

                return when (animation) {
                    "flyInLeftToRight" -> FrameTransform(-remaining, 0f, 1f, 1f)
                    "flyInRightToLeft" -> FrameTransform(remaining, 0f, 1f, 1f)
                    "flyInTopToBottom" -> FrameTransform(0f, -remaining, 1f, 1f)
                    "flyInBottomToTop" -> FrameTransform(0f, remaining, 1f, 1f)
                    "zoomIn" -> FrameTransform(0f, 0f, 0.72f + 0.28f * eased, eased)
                    "zoomOut" -> FrameTransform(0f, 0f, 1.28f - 0.28f * eased, eased)
                    "none" -> RESTING
                    else -> FrameTransform(-remaining, 0f, 1f, 1f)
                }
            }
        }
    }

    private val methodChannel = MethodChannel(messenger, "com.sun.pic_grid/video_exporter")
    private val progressChannel = EventChannel(messenger, "com.sun.pic_grid/video_exporter_progress")
    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor = Executors.newSingleThreadExecutor()

    @Volatile
    private var progressSink: EventChannel.EventSink? = null

    init {
        methodChannel.setMethodCallHandler(this)
        progressChannel.setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        progressSink = events
    }

    override fun onCancel(arguments: Any?) {
        progressSink = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "exportSlideshow") {
            result.notImplemented()
            return
        }

        val width = call.argument<Int>("width") ?: 0
        val height = call.argument<Int>("height") ?: 0
        val fps = call.argument<Int>("fps") ?: 30
        val audioPath = call.argument<String>("audioPath")
        val rawClips = call.argument<List<Map<String, Any>>>("clips").orEmpty()

        val clips = rawClips.mapNotNull { item ->
            val path = item["path"] as? String ?: return@mapNotNull null
            val animation = item["animation"] as? String ?: "flyInLeftToRight"
            val durationMs = (item["durationMs"] as? Number)?.toInt() ?: return@mapNotNull null
            val transitionMs = (item["transitionMs"] as? Number)?.toInt() ?: 0
            if (durationMs <= 0) return@mapNotNull null
            ClipSpec(
                path = path,
                animation = animation,
                durationMs = durationMs,
                transitionMs = transitionMs.coerceIn(0, durationMs),
            )
        }

        if (width <= 0 || height <= 0 || fps <= 0 || clips.isEmpty()) {
            result.error("INVALID_ARGS", "Invalid export parameters.", null)
            return
        }

        executor.execute {
            try {
                val outputPath = exportVideo(clips, width, height, fps, audioPath)
                mainHandler.post { result.success(outputPath) }
            } catch (error: Throwable) {
                mainHandler.post {
                    result.error(
                        "EXPORT_FAILED",
                        error.message ?: error.javaClass.simpleName,
                        null,
                    )
                }
            }
        }
    }

    private fun emitProgress(progress: Double) {
        mainHandler.post { progressSink?.success(progress.coerceIn(0.0, 1.0)) }
    }

    private fun exportVideo(
        clips: List<ClipSpec>,
        width: Int,
        height: Int,
        fps: Int,
        audioPath: String?,
    ): String {
        val validAudioFile = audioPath?.takeIf { it.isNotEmpty() }?.let { File(it) }
            ?.takeIf { it.exists() && it.length() > 0 }
        val hasAudio = validAudioFile != null
        val videoWeight = if (hasAudio) 0.80 else 1.0

        val totalDurationMs = clips.sumOf { it.durationMs }
        val totalDurationUs = totalDurationMs * 1000L

        val stamp = System.currentTimeMillis()
        val videoOnlyFile = File(context.cacheDir, "pic_grid_video_$stamp.mp4")
        if (videoOnlyFile.exists()) videoOnlyFile.delete()

        renderVideoOnly(
            clips = clips,
            width = width,
            height = height,
            fps = fps,
            outputFile = videoOnlyFile,
            progressWeight = videoWeight,
        )

        if (validAudioFile == null) {
            return videoOnlyFile.absolutePath
        }

        val audioOnlyFile = File(context.cacheDir, "pic_grid_audio_aac_$stamp.m4a")
        val finalOutputFile = File(context.cacheDir, "pic_grid_video_audio_$stamp.mp4")
        if (audioOnlyFile.exists()) audioOnlyFile.delete()
        if (finalOutputFile.exists()) finalOutputFile.delete()

        try {
            encodeLoopingAacAudio(
                sourceAudioPath = validAudioFile.absolutePath,
                targetDurationUs = totalDurationUs,
                outputFile = audioOnlyFile,
            )
            emitProgress(0.95)
            muxVideoAndAudio(
                videoFile = videoOnlyFile,
                audioFile = audioOnlyFile,
                targetDurationUs = totalDurationUs,
                outputFile = finalOutputFile,
            )
            emitProgress(1.0)
            return finalOutputFile.absolutePath
        } finally {
            videoOnlyFile.delete()
            audioOnlyFile.delete()
        }
    }

    private fun renderVideoOnly(
        clips: List<ClipSpec>,
        width: Int,
        height: Int,
        fps: Int,
        outputFile: File,
        progressWeight: Double,
    ) {
        val preparedBitmaps = mutableListOf<Bitmap>()
        var codec: MediaCodec? = null
        var muxer: MediaMuxer? = null
        var muxerStarted = false

        try {
            for (clip in clips) {
                val bitmap = loadAspectFillBitmap(clip.path, width, height)
                    ?: throw IllegalStateException("Failed to load image: ${clip.path}")
                preparedBitmaps.add(bitmap)
            }

            val totalDurationMs = clips.sumOf { it.durationMs }
            val totalFrames = max(1, (totalDurationMs * fps / 1000.0).roundToInt())

            val format = MediaFormat.createVideoFormat(MediaFormat.MIMETYPE_VIDEO_AVC, width, height).apply {
                setInteger(
                    MediaFormat.KEY_COLOR_FORMAT,
                    MediaCodecInfo.CodecCapabilities.COLOR_FormatSurface,
                )
                setInteger(MediaFormat.KEY_BIT_RATE, max(2_500_000, width * height * 6))
                setInteger(MediaFormat.KEY_FRAME_RATE, fps)
                setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    setInteger(MediaFormat.KEY_MAX_B_FRAMES, 0)
                }
            }

            codec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_VIDEO_AVC)
            codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            val inputSurface = codec.createInputSurface()
            codec.start()

            muxer = MediaMuxer(outputFile.absolutePath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            val bufferInfo = MediaCodec.BufferInfo()
            var trackIndex = -1
            var outputFrameIndex = 0L
            val frameDurationUs = 1_000_000L / fps

            fun drainEncoder(endOfStream: Boolean) {
                val activeCodec = codec
                val activeMuxer = muxer

                if (endOfStream) {
                    activeCodec.signalEndOfInputStream()
                }

                var eosRetries = 0
                while (true) {
                    val outputIndex = activeCodec.dequeueOutputBuffer(bufferInfo, 10_000L)
                    when {
                        outputIndex == MediaCodec.INFO_TRY_AGAIN_LATER -> {
                            if (!endOfStream) break
                            eosRetries++
                            if (eosRetries > 500) break
                        }
                        outputIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                            if (muxerStarted) {
                                throw IllegalStateException("Output format changed twice.")
                            }
                            trackIndex = activeMuxer.addTrack(activeCodec.outputFormat)
                            activeMuxer.start()
                            muxerStarted = true
                        }
                        outputIndex >= 0 -> {
                            val encodedData = activeCodec.getOutputBuffer(outputIndex)
                            if (encodedData != null) {
                                val isConfig = (bufferInfo.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG) != 0
                                if (!isConfig && bufferInfo.size > 0 && muxerStarted) {
                                    encodedData.position(bufferInfo.offset)
                                    encodedData.limit(bufferInfo.offset + bufferInfo.size)
                                    // Replace wall-clock surface timestamps with exact frame PTS.
                                    bufferInfo.presentationTimeUs = outputFrameIndex * frameDurationUs
                                    outputFrameIndex++
                                    activeMuxer.writeSampleData(trackIndex, encodedData, bufferInfo)
                                }
                            }
                            activeCodec.releaseOutputBuffer(outputIndex, false)
                            if ((bufferInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                                break
                            }
                        }
                    }
                }
            }

            val bitmapPaint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
            var lastReportedPercent = -1

            for (frameIndex in 0 until totalFrames) {
                drainEncoder(endOfStream = false)

                val canvas = inputSurface.lockCanvas(null)
                try {
                    val timeMs = (frameIndex * 1000.0 / fps).roundToInt()
                    renderFrame(
                        canvas = canvas,
                        width = width.toFloat(),
                        height = height.toFloat(),
                        timeMs = timeMs,
                        clips = clips,
                        bitmaps = preparedBitmaps,
                        paint = bitmapPaint,
                    )
                } finally {
                    inputSurface.unlockCanvasAndPost(canvas)
                }

                val overall = ((frameIndex + 1).toDouble() / totalFrames) * progressWeight
                val percent = (overall * 100.0).toInt()
                if (percent != lastReportedPercent) {
                    lastReportedPercent = percent
                    emitProgress(overall)
                }
            }

            drainEncoder(endOfStream = true)
            inputSurface.release()
        } finally {
            try {
                codec?.stop()
            } catch (_: Throwable) {
            }
            try {
                codec?.release()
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
            for (bitmap in preparedBitmaps) {
                if (!bitmap.isRecycled) bitmap.recycle()
            }
        }
    }

    /**
     * Decodes any Android-supported audio file (MP3, M4A, WAV, AAC, OGG, etc.),
     * loops or trims it to match [targetDurationUs] with a 1-second fade-out,
     * and encodes it to an AAC `.m4a` track ready for zero-reencode muxing.
     */
    private fun encodeLoopingAacAudio(
        sourceAudioPath: String,
        targetDurationUs: Long,
        outputFile: File,
    ) {
        val extractor = MediaExtractor()
        var decoder: MediaCodec? = null
        var encoder: MediaCodec? = null
        var muxer: MediaMuxer? = null
        var muxerStarted = false

        try {
            extractor.setDataSource(sourceAudioPath)
            var audioTrackIndex = -1
            var sourceFormat: MediaFormat? = null
            for (i in 0 until extractor.trackCount) {
                val fmt = extractor.getTrackFormat(i)
                val mime = fmt.getString(MediaFormat.KEY_MIME) ?: continue
                if (mime.startsWith("audio/")) {
                    audioTrackIndex = i
                    sourceFormat = fmt
                    break
                }
            }
            if (audioTrackIndex < 0 || sourceFormat == null) {
                throw IllegalStateException("No audio track found in selected file.")
            }

            extractor.selectTrack(audioTrackIndex)
            val sourceMime = sourceFormat.getString(MediaFormat.KEY_MIME)!!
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

            decoder = MediaCodec.createDecoderByType(sourceMime)
            decoder.configure(sourceFormat, null, null, 0)
            decoder.start()

            muxer = MediaMuxer(outputFile.absolutePath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            var muxerTrackIndex = -1

            val decoderInfo = MediaCodec.BufferInfo()
            val encoderInfo = MediaCodec.BufferInfo()
            var totalSamplesEncoded = 0L
            var targetSamples = (targetDurationUs * sampleRate) / 1_000_000L
            val fadeDurationUs = min(1_000_000L, targetDurationUs)
            val fadeStartUs = targetDurationUs - fadeDurationUs

            fun ensureEncoderStarted() {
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

            fun drainAudioEncoder(waitForEos: Boolean) {
                val activeEncoder = encoder ?: return
                val activeMuxer = muxer
                var retries = 0
                while (true) {
                    val outIdx = activeEncoder.dequeueOutputBuffer(encoderInfo, 5_000L)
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
                            val encodedBuf = activeEncoder.getOutputBuffer(outIdx)
                            if (encodedBuf != null) {
                                val isConfig =
                                    (encoderInfo.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG) != 0
                                if (!isConfig && encoderInfo.size > 0 && muxerStarted) {
                                    encodedBuf.position(encoderInfo.offset)
                                    encodedBuf.limit(encoderInfo.offset + encoderInfo.size)
                                    activeMuxer.writeSampleData(muxerTrackIndex, encodedBuf, encoderInfo)
                                }
                            }
                            activeEncoder.releaseOutputBuffer(outIdx, false)
                            if ((encoderInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                                break
                            }
                        }
                    }
                }
            }

            fun feedPcmToEncoder(pcmBytes: ByteArray, length: Int) {
                ensureEncoderStarted()
                val activeEncoder = encoder ?: return
                var offset = 0
                val bytesPerFrame = channelCount * 2
                while (offset < length && totalSamplesEncoded < targetSamples) {
                    drainAudioEncoder(waitForEos = false)
                    val inIdx = activeEncoder.dequeueInputBuffer(10_000L)
                    if (inIdx < 0) continue

                    val inBuf = activeEncoder.getInputBuffer(inIdx) ?: continue
                    inBuf.clear()

                    val remainingFrames = targetSamples - totalSamplesEncoded
                    val maxBytesByTarget = (remainingFrames * bytesPerFrame)
                        .coerceAtMost(Int.MAX_VALUE.toLong()).toInt()
                    val chunkBytes = min(min(inBuf.capacity(), length - offset), maxBytesByTarget)
                    val alignedBytes = (chunkBytes / bytesPerFrame) * bytesPerFrame
                    if (alignedBytes <= 0) break

                    // Apply 1-second linear fade-out on 16-bit little-endian PCM samples.
                    val chunkCopy = pcmBytes.copyOfRange(offset, offset + alignedBytes)
                    val framesInChunk = alignedBytes / bytesPerFrame
                    val chunkStartUs = (totalSamplesEncoded * 1_000_000L) / sampleRate
                    val chunkEndUs = ((totalSamplesEncoded + framesInChunk) * 1_000_000L) / sampleRate
                    if (fadeDurationUs > 0 && chunkEndUs > fadeStartUs) {
                        val shortBuf = ByteBuffer.wrap(chunkCopy)
                            .order(ByteOrder.LITTLE_ENDIAN)
                            .asShortBuffer()
                        for (frame in 0 until framesInChunk) {
                            val sampleUs = ((totalSamplesEncoded + frame) * 1_000_000L) / sampleRate
                            if (sampleUs > fadeStartUs) {
                                val gain = ((targetDurationUs - sampleUs).toFloat() / fadeDurationUs.toFloat())
                                    .coerceIn(0f, 1f)
                                val baseIdx = frame * channelCount
                                for (ch in 0 until channelCount) {
                                    val s = shortBuf.get(baseIdx + ch)
                                    shortBuf.put(baseIdx + ch, (s * gain).roundToInt().toShort())
                                }
                            }
                        }
                    }

                    inBuf.put(chunkCopy)
                    activeEncoder.queueInputBuffer(inIdx, 0, alignedBytes, chunkStartUs, 0)
                    totalSamplesEncoded += framesInChunk
                    offset += alignedBytes
                }
            }

            var loopEmptyReads = 0
            while (totalSamplesEncoded < targetSamples) {
                val inIdx = decoder.dequeueInputBuffer(5_000L)
                if (inIdx >= 0) {
                    val inBuf = decoder.getInputBuffer(inIdx)
                    if (inBuf != null) {
                        var sampleSize = extractor.readSampleData(inBuf, 0)
                        if (sampleSize < 0) {
                            // Loop source audio back to the beginning.
                            extractor.seekTo(0L, MediaExtractor.SEEK_TO_CLOSEST_SYNC)
                            sampleSize = extractor.readSampleData(inBuf, 0)
                            if (sampleSize < 0) {
                                loopEmptyReads++
                                if (loopEmptyReads > 5) break
                                decoder.queueInputBuffer(inIdx, 0, 0, 0L, 0)
                            } else {
                                val pts = extractor.sampleTime.coerceAtLeast(0L)
                                decoder.queueInputBuffer(inIdx, 0, sampleSize, pts, 0)
                                extractor.advance()
                            }
                        } else {
                            loopEmptyReads = 0
                            val pts = extractor.sampleTime.coerceAtLeast(0L)
                            decoder.queueInputBuffer(inIdx, 0, sampleSize, pts, 0)
                            extractor.advance()
                        }
                    }
                }

                val outIdx = decoder.dequeueOutputBuffer(decoderInfo, 5_000L)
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
                            targetSamples = (targetDurationUs * sampleRate) / 1_000_000L
                        }
                    }
                    outIdx >= 0 -> {
                        val outBuf = decoder.getOutputBuffer(outIdx)
                        if (outBuf != null && decoderInfo.size > 0) {
                            val bytes = ByteArray(decoderInfo.size)
                            outBuf.position(decoderInfo.offset)
                            outBuf.get(bytes)
                            feedPcmToEncoder(bytes, bytes.size)
                        }
                        decoder.releaseOutputBuffer(outIdx, false)
                    }
                }
            }

            // Signal EOS to AAC encoder and drain remaining packets.
            val activeEncoder = encoder
            if (activeEncoder != null) {
                var eosQueued = false
                for (attempt in 0 until 200) {
                    drainAudioEncoder(waitForEos = false)
                    val inIdx = activeEncoder.dequeueInputBuffer(10_000L)
                    if (inIdx >= 0) {
                        val endPts = (totalSamplesEncoded * 1_000_000L) / sampleRate
                        activeEncoder.queueInputBuffer(
                            inIdx,
                            0,
                            0,
                            endPts,
                            MediaCodec.BUFFER_FLAG_END_OF_STREAM,
                        )
                        eosQueued = true
                        break
                    }
                }
                if (eosQueued) {
                    drainAudioEncoder(waitForEos = true)
                }
            }
        } finally {
            try {
                extractor.release()
            } catch (_: Throwable) {
            }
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

    private fun muxVideoAndAudio(
        videoFile: File,
        audioFile: File,
        targetDurationUs: Long,
        outputFile: File,
    ) {
        val videoExtractor = MediaExtractor()
        val audioExtractor = MediaExtractor()
        var muxer: MediaMuxer? = null
        var muxerStarted = false

        try {
            videoExtractor.setDataSource(videoFile.absolutePath)
            var videoTrackIndex = -1
            for (i in 0 until videoExtractor.trackCount) {
                val mime = videoExtractor.getTrackFormat(i).getString(MediaFormat.KEY_MIME) ?: continue
                if (mime.startsWith("video/")) {
                    videoTrackIndex = i
                    break
                }
            }
            if (videoTrackIndex < 0) {
                throw IllegalStateException("Missing video track for muxing.")
            }
            videoExtractor.selectTrack(videoTrackIndex)
            val videoFormat = videoExtractor.getTrackFormat(videoTrackIndex)

            audioExtractor.setDataSource(audioFile.absolutePath)
            var audioTrackIndex = -1
            for (i in 0 until audioExtractor.trackCount) {
                val mime = audioExtractor.getTrackFormat(i).getString(MediaFormat.KEY_MIME) ?: continue
                if (mime.startsWith("audio/")) {
                    audioTrackIndex = i
                    break
                }
            }
            if (audioTrackIndex < 0) {
                throw IllegalStateException("Missing encoded audio track for muxing.")
            }
            audioExtractor.selectTrack(audioTrackIndex)
            val audioFormat = audioExtractor.getTrackFormat(audioTrackIndex)

            muxer = MediaMuxer(outputFile.absolutePath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            val outVideoTrack = muxer.addTrack(videoFormat)
            val outAudioTrack = muxer.addTrack(audioFormat)
            muxer.start()
            muxerStarted = true

            val buffer = ByteBuffer.allocateDirect(512 * 1024)
            val info = MediaCodec.BufferInfo()

            // Copy video track samples.
            while (true) {
                buffer.clear()
                val size = videoExtractor.readSampleData(buffer, 0)
                if (size < 0) break
                info.offset = 0
                info.size = size
                info.presentationTimeUs = videoExtractor.sampleTime.coerceAtLeast(0L)
                info.flags = mapExtractorFlags(videoExtractor.sampleFlags)
                muxer.writeSampleData(outVideoTrack, buffer, info)
                videoExtractor.advance()
            }

            // Copy audio track samples up to video duration.
            while (true) {
                buffer.clear()
                val size = audioExtractor.readSampleData(buffer, 0)
                if (size < 0) break
                val pts = audioExtractor.sampleTime.coerceAtLeast(0L)
                if (pts > targetDurationUs) break
                info.offset = 0
                info.size = size
                info.presentationTimeUs = pts
                info.flags = mapExtractorFlags(audioExtractor.sampleFlags)
                muxer.writeSampleData(outAudioTrack, buffer, info)
                audioExtractor.advance()
            }
        } finally {
            try {
                videoExtractor.release()
            } catch (_: Throwable) {
            }
            try {
                audioExtractor.release()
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

    private fun mapExtractorFlags(extractorFlags: Int): Int {
        var codecFlags = 0
        if ((extractorFlags and MediaExtractor.SAMPLE_FLAG_SYNC) != 0) {
            codecFlags = codecFlags or MediaCodec.BUFFER_FLAG_KEY_FRAME
        }
        return codecFlags
    }

    private fun renderFrame(
        canvas: Canvas,
        width: Float,
        height: Float,
        timeMs: Int,
        clips: List<ClipSpec>,
        bitmaps: List<Bitmap>,
        paint: Paint,
    ) {
        canvas.drawColor(Color.BLACK)

        var elapsed = 0
        var activeIndex = clips.lastIndex
        var localMs = clips[activeIndex].durationMs

        for (index in clips.indices) {
            val clip = clips[index]
            if (timeMs < elapsed + clip.durationMs) {
                activeIndex = index
                localMs = max(0, timeMs - elapsed)
                break
            }
            elapsed += clip.durationMs
        }

        val activeClip = clips[activeIndex]
        val progress = if (activeClip.transitionMs > 0) {
            (localMs.toFloat() / activeClip.transitionMs.toFloat()).coerceIn(0f, 1f)
        } else {
            1f
        }
        val transform = FrameTransform.evaluate(activeClip.animation, progress)

        if (activeIndex > 0 && progress < 1f) {
            paint.alpha = 255
            canvas.drawBitmap(bitmaps[activeIndex - 1], 0f, 0f, paint)
        }

        val dx = transform.dxFraction * width
        val dy = transform.dyFraction * height

        canvas.save()
        canvas.translate(width * 0.5f + dx, height * 0.5f + dy)
        canvas.scale(transform.scale, transform.scale)
        paint.alpha = (transform.alpha.coerceIn(0f, 1f) * 255f).roundToInt()
        canvas.drawBitmap(bitmaps[activeIndex], -width * 0.5f, -height * 0.5f, paint)
        canvas.restore()
    }

    private fun loadAspectFillBitmap(path: String, targetWidth: Int, targetHeight: Int): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null

        var sampleSize = 1
        while (
            bounds.outWidth / (sampleSize * 2) >= targetWidth &&
            bounds.outHeight / (sampleSize * 2) >= targetHeight
        ) {
            sampleSize *= 2
        }

        val decodeOptions = BitmapFactory.Options().apply {
            inSampleSize = sampleSize
            inPreferredConfig = Bitmap.Config.ARGB_8888
        }
        val decoded = BitmapFactory.decodeFile(path, decodeOptions) ?: return null
        val oriented = applyExifOrientation(decoded, path)

        val output = Bitmap.createBitmap(targetWidth, targetHeight, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(output)
        canvas.drawColor(Color.BLACK)

        val scale = max(
            targetWidth.toFloat() / oriented.width.toFloat(),
            targetHeight.toFloat() / oriented.height.toFloat(),
        )
        val drawWidth = oriented.width * scale
        val drawHeight = oriented.height * scale
        val left = (targetWidth - drawWidth) * 0.5f
        val top = (targetHeight - drawHeight) * 0.5f

        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        canvas.drawBitmap(
            oriented,
            null,
            RectF(left, top, left + drawWidth, top + drawHeight),
            paint,
        )

        if (oriented !== decoded && !decoded.isRecycled) decoded.recycle()
        if (!oriented.isRecycled) oriented.recycle()
        return output
    }

    private fun applyExifOrientation(bitmap: Bitmap, path: String): Bitmap {
        val orientation = try {
            ExifInterface(path).getAttributeInt(
                ExifInterface.TAG_ORIENTATION,
                ExifInterface.ORIENTATION_NORMAL,
            )
        } catch (_: Throwable) {
            ExifInterface.ORIENTATION_NORMAL
        }

        val matrix = Matrix()
        when (orientation) {
            ExifInterface.ORIENTATION_ROTATE_90 -> matrix.postRotate(90f)
            ExifInterface.ORIENTATION_ROTATE_180 -> matrix.postRotate(180f)
            ExifInterface.ORIENTATION_ROTATE_270 -> matrix.postRotate(270f)
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.postScale(-1f, 1f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> matrix.postScale(1f, -1f)
            ExifInterface.ORIENTATION_TRANSPOSE -> {
                matrix.postRotate(90f)
                matrix.postScale(-1f, 1f)
            }
            ExifInterface.ORIENTATION_TRANSVERSE -> {
                matrix.postRotate(270f)
                matrix.postScale(-1f, 1f)
            }
            else -> return bitmap
        }

        val transformed = Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
        if (transformed !== bitmap) bitmap.recycle()
        return transformed
    }
}
