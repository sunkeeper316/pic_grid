import 'dart:io';

import 'package:flutter/services.dart';

/// Represents an audio file imported from the user's device.
class PickedAudioFile {
  const PickedAudioFile({required this.path, required this.name});

  final String path;
  final String name;
}

/// Bridges Flutter to native audio file picking and synchronized preview
/// playback (AVAudioPlayer on iOS, MediaPlayer on Android).
class PhotoVideoAudioService {
  PhotoVideoAudioService._();

  static const MethodChannel _channel = MethodChannel(
    'com.sun.pic_grid/video_audio',
  );

  static bool get _isSupported => Platform.isIOS || Platform.isAndroid;

  /// Opens the native file picker for audio files and returns a readable local
  /// file path + display name, or `null` if the user cancels.
  static Future<PickedAudioFile?> pickAudioFile() async {
    if (!_isSupported) return null;
    final raw = await _channel.invokeMapMethod<String, dynamic>(
      'pickAudioFile',
    );
    if (raw == null) return null;
    final path = raw['path'] as String?;
    final name = raw['name'] as String?;
    if (path == null || path.isEmpty) return null;
    return PickedAudioFile(
      path: path,
      name: (name != null && name.isNotEmpty)
          ? name
          : path.split(Platform.pathSeparator).last,
    );
  }

  /// Loads [path] into the native preview player (looping enabled).
  static Future<void> prepare(String path) async {
    if (!_isSupported) return;
    await _channel.invokeMethod<void>('prepareAudio', {'path': path});
  }

  /// Seeks to [positionMs] (wrapped to track duration) and starts playback.
  static Future<void> play({int positionMs = 0}) async {
    if (!_isSupported) return;
    await _channel.invokeMethod<void>('playAudio', {'positionMs': positionMs});
  }

  /// Pauses preview audio playback without unloading the track.
  static Future<void> pause() async {
    if (!_isSupported) return;
    await _channel.invokeMethod<void>('pauseAudio');
  }

  /// Seeks preview audio to [positionMs] (wrapped to track duration).
  static Future<void> seek(int positionMs) async {
    if (!_isSupported) return;
    await _channel.invokeMethod<void>('seekAudio', {'positionMs': positionMs});
  }

  /// Stops and releases the native preview audio player.
  static Future<void> stop() async {
    if (!_isSupported) return;
    await _channel.invokeMethod<void>('stopAudio');
  }
}
