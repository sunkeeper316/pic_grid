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
import java.util.concurrent.Executors
import kotlin.math.max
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
                val outputPath = exportVideo(clips, width, height, fps)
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
        mainHandler.post { progressSink?.success(progress) }
    }

    private fun exportVideo(
        clips: List<ClipSpec>,
        width: Int,
        height: Int,
        fps: Int,
    ): String {
        val preparedBitmaps = mutableListOf<Bitmap>()
        var codec: MediaCodec? = null
        var muxer: MediaMuxer? = null
        var muxerStarted = false

        val outputFile = File(
            context.cacheDir,
            "pic_grid_video_${System.currentTimeMillis()}.mp4",
        )
        if (outputFile.exists()) outputFile.delete()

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

                val percent = (((frameIndex + 1).toDouble() / totalFrames) * 100.0).toInt()
                if (percent != lastReportedPercent) {
                    lastReportedPercent = percent
                    emitProgress((frameIndex + 1).toDouble() / totalFrames)
                }
            }

            drainEncoder(endOfStream = true)
            inputSurface.release()
            return outputFile.absolutePath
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
