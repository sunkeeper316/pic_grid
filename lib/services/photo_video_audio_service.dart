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
    return _invokeAudioPicker('pickAudioFile');
  }

  /// Opens the native gallery video picker and extracts the video's audio track
  /// into a local `.m4a` file.
  ///
  /// Throws a [PlatformException] with code `NO_AUDIO_TRACK` if the chosen
  /// video has no sound.
  static Future<PickedAudioFile?> pickAudioFromVideo() async {
    return _invokeAudioPicker('pickAudioFromVideo');
  }

  /// Opens the native music library picker (iOS Music / Android local audio).
  ///
  /// Throws a [PlatformException] with code `DRM_PROTECTED` if the chosen song
  /// is DRM-encrypted (e.g. Apple Music streaming).
  static Future<PickedAudioFile?> pickAudioFromMusicLibrary() async {
    return _invokeAudioPicker('pickAudioFromMusicLibrary');
  }

  static Future<PickedAudioFile?> _invokeAudioPicker(String method) async {
    if (!_isSupported) return null;
    final raw = await _channel.invokeMapMethod<String, dynamic>(method);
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
