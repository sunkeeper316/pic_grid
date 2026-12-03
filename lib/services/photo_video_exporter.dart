import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:pic_grid/model/photo_video_clip.dart';

/// Bridges Flutter to native hardware-accelerated MP4 exporters on iOS
/// (AVAssetWriter) and Android (MediaCodec + MediaMuxer).
class PhotoVideoExporter {
  PhotoVideoExporter._();

  static const MethodChannel _methodChannel = MethodChannel(
    'com.sun.pic_grid/video_exporter',
  );
  static const EventChannel _progressChannel = EventChannel(
    'com.sun.pic_grid/video_exporter_progress',
  );

  static const int defaultFps = 30;

  static Future<String> export({
    required List<PhotoVideoClip> clips,
    required VideoAspectRatio aspectRatio,
    String? audioPath,
    int fps = defaultFps,
    void Function(double progress)? onProgress,
  }) async {
    if (!Platform.isIOS && !Platform.isAndroid) {
      throw UnsupportedError('Video export is only supported on iOS/Android.');
    }
    if (clips.isEmpty) {
      throw ArgumentError('At least one photo clip is required.');
    }

    StreamSubscription<dynamic>? progressSub;
    if (onProgress != null) {
      progressSub = _progressChannel.receiveBroadcastStream().listen((event) {
        if (event is num) {
          onProgress(event.toDouble().clamp(0.0, 1.0));
        }
      }, onError: (_) {});
    }

    try {
      final path = await _methodChannel.invokeMethod<String>(
        'exportSlideshow',
        {
          'width': aspectRatio.width,
          'height': aspectRatio.height,
          'fps': fps,
          'clips': clips.map((clip) => clip.toExportJson()).toList(),
          if (audioPath != null && audioPath.isNotEmpty) 'audioPath': audioPath,
        },
      );
      if (path == null || path.isEmpty) {
        throw StateError('Native exporter returned an empty file path.');
      }
      onProgress?.call(1.0);
      return path;
    } finally {
      await progressSub?.cancel();
    }
  }
}
