package com.sun.pic_grid

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var videoExporter: PhotoVideoExporter? = null
    private var videoAudioBridge: PhotoVideoAudioBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        videoExporter = PhotoVideoExporter(
            context = applicationContext,
            messenger = messenger,
        )
        videoAudioBridge = PhotoVideoAudioBridge(
            activity = this,
            messenger = messenger,
        )
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (videoAudioBridge?.handleActivityResult(requestCode, resultCode, data) == true) {
            return
        }
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        videoAudioBridge?.releasePlayer()
        super.onDestroy()
    }
}
