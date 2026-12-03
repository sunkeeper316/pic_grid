import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pic_grid/generated/l10n.dart';
import 'package:pic_grid/model/photo_video_clip.dart';
import 'package:pic_grid/model/photo_video_project.dart';
import 'package:pic_grid/services/photo_video_audio_service.dart';
import 'package:pic_grid/services/photo_video_exporter.dart';
import 'package:pic_grid/services/photo_video_project_service.dart';
import 'package:pic_grid/services/review_prompt_service.dart';
import 'package:pic_grid/ui/view/photo_picker/photo_picker_view.dart';

enum MusicImportSource { video, musicLibrary, files }

class PhotoVideoViewController extends GetxController
    with GetSingleTickerProviderStateMixin {
  final clips = <PhotoVideoClip>[].obs;
  final aspectRatio = VideoAspectRatio.portrait9x16.obs;
  final isPlaying = false.obs;
  final currentTimeMs = 0.obs;
  final isExporting = false.obs;
  final exportProgress = 0.0.obs;
  final isImportingAudio = false.obs;
  final selectedAudioPath = RxnString();
  final selectedAudioName = RxnString();

  Ticker? _ticker;
  Duration? _lastTickElapsed;
  int? _editingClipIndex;
  String? _projectId;

  int get totalDurationMs =>
      clips.fold<int>(0, (sum, clip) => sum + clip.durationMs);

  @override
  void onInit() {
    super.onInit();
    _ticker = createTicker(_onTick);
    final arguments = Get.arguments;
    if (arguments is PhotoVideoProject) {
      _loadProject(arguments);
    } else if (arguments is List<XFile> && arguments.isNotEmpty) {
      _projectId = null;
      _setImages(arguments.take(PhotoPickerView.maxAssets).toList());
    }
  }

  void _loadProject(PhotoVideoProject project) {
    _projectId = project.id;
    aspectRatio.value = project.aspectRatio;
    clips.assignAll(project.clips);
    currentTimeMs.value = 0;
    final audioPath = project.audioPath;
    if (audioPath != null && File(audioPath).existsSync()) {
      unawaited(
        _loadAudioTrack(
          path: audioPath,
          name: project.audioName ?? audioPath.split(Platform.pathSeparator).last,
          autoplay: true,
        ),
      );
    } else {
      play();
    }
  }

  @override
  void onClose() {
    _ticker?.dispose();
    unawaited(PhotoVideoAudioService.stop());
    super.onClose();
  }

  void _setImages(List<XFile> images) {
    clips.assignAll(PhotoVideoClip.buildRandomized(images));
    currentTimeMs.value = 0;
    play();
  }

  void _onTick(Duration elapsed) {
    final total = totalDurationMs;
    if (total <= 0) {
      pause();
      return;
    }

    final previous = _lastTickElapsed;
    _lastTickElapsed = elapsed;
    if (previous == null) return;

    final deltaMs = (elapsed - previous).inMilliseconds;
    if (deltaMs <= 0) return;

    final editingIndex = _editingClipIndex;
    if (editingIndex != null && editingIndex >= 0 && editingIndex < clips.length) {
      final start = clipStartMs(editingIndex);
      final duration = clips[editingIndex].durationMs;
      if (duration > 0) {
        final offset = (currentTimeMs.value - start).clamp(0, duration - 1);
        final wrappedOffset = (offset + deltaMs) % duration;
        final nextTime = start + wrappedOffset;
        if (wrappedOffset < offset && selectedAudioPath.value != null) {
          unawaited(PhotoVideoAudioService.seek(nextTime));
        }
        currentTimeMs.value = nextTime;
        return;
      }
    }

    final previousTime = currentTimeMs.value;
    final nextTime = (previousTime + deltaMs) % total;
    currentTimeMs.value = nextTime;
    if (nextTime < previousTime && selectedAudioPath.value != null) {
      unawaited(PhotoVideoAudioService.seek(nextTime));
    }
  }

  void startEditingClip(int index) {
    if (index < 0 || index >= clips.length) return;
    _editingClipIndex = index;
    seekToClip(index);
  }

  void stopEditingClip() {
    _editingClipIndex = null;
  }

  void play() {
    if (clips.isEmpty || isExporting.value) return;
    if (!(_ticker?.isActive ?? false)) {
      _lastTickElapsed = null;
      _ticker?.start();
    }
    isPlaying.value = true;
    if (selectedAudioPath.value != null) {
      unawaited(PhotoVideoAudioService.play(positionMs: currentTimeMs.value));
    }
  }

  void pause() {
    if (_ticker?.isActive ?? false) {
      _ticker?.stop();
    }
    _lastTickElapsed = null;
    isPlaying.value = false;
    unawaited(PhotoVideoAudioService.pause());
  }

  void togglePlayback() {
    if (isPlaying.value) {
      pause();
    } else {
      play();
    }
  }

  void seekToMs(int ms) {
    final total = totalDurationMs;
    if (total <= 0) {
      currentTimeMs.value = 0;
      return;
    }
    final next = ms.clamp(0, total - 1);
    currentTimeMs.value = next;
    if (selectedAudioPath.value != null) {
      unawaited(PhotoVideoAudioService.seek(next));
    }
  }

  void seekToClip(int index) {
    if (index < 0 || index >= clips.length) return;
    seekToMs(clipStartMs(index));
    if (!isPlaying.value) {
      play();
    }
  }

  int clipStartMs(int index) {
    var elapsed = 0;
    for (var i = 0; i < index && i < clips.length; i++) {
      elapsed += clips[i].durationMs;
    }
    return elapsed;
  }

  ({int index, int localMs}) resolveClipAt(int timeMs) {
    if (clips.isEmpty) return (index: 0, localMs: 0);
    var elapsed = 0;
    for (var i = 0; i < clips.length; i++) {
      final clip = clips[i];
      if (timeMs < elapsed + clip.durationMs) {
        return (index: i, localMs: (timeMs - elapsed).clamp(0, clip.durationMs));
      }
      elapsed += clip.durationMs;
    }
    final lastIndex = clips.length - 1;
    return (index: lastIndex, localMs: clips[lastIndex].durationMs);
  }

  void randomizeAnimations() {
    if (clips.isEmpty || isExporting.value) return;
    final images = clips.map((clip) => clip.image).toList();
    final randomized = PhotoVideoClip.buildRandomized(images);
    for (var i = 0; i < clips.length; i++) {
      clips[i] = clips[i].copyWith(animation: randomized[i].animation);
    }
    currentTimeMs.value = 0;
    play();
  }

  void updateClipAnimation(int index, PhotoAnimationType animation) {
    if (index < 0 || index >= clips.length || isExporting.value) return;
    clips[index] = clips[index].copyWith(animation: animation);
    seekToClip(index);
  }

  void updateClipDuration(int index, int durationMs) {
    if (index < 0 || index >= clips.length || isExporting.value) return;
    final clampedDuration = durationMs.clamp(
      PhotoVideoClip.minDurationMs,
      PhotoVideoClip.maxDurationMs,
    );
    final current = clips[index];
    final clampedTransition = current.transitionMs.clamp(0, clampedDuration);
    clips[index] = current.copyWith(
      durationMs: clampedDuration,
      transitionMs: clampedTransition,
    );
    seekToClip(index);
  }

  void updateClipTransition(int index, int transitionMs) {
    if (index < 0 || index >= clips.length || isExporting.value) return;
    final current = clips[index];
    final clampedTransition = transitionMs.clamp(0, current.durationMs);
    clips[index] = current.copyWith(transitionMs: clampedTransition);
    seekToClip(index);
  }

  void setAspectRatio(VideoAspectRatio ratio) {
    aspectRatio.value = ratio;
  }

  Future<void> importMusic(MusicImportSource source) async {
    if (isExporting.value || isImportingAudio.value) return;
    final wasPlaying = isPlaying.value;
    pause();
    isImportingAudio.value = true;

    try {
      final picked = switch (source) {
        MusicImportSource.video =>
          await PhotoVideoAudioService.pickAudioFromVideo(),
        MusicImportSource.musicLibrary =>
          await PhotoVideoAudioService.pickAudioFromMusicLibrary(),
        MusicImportSource.files => await PhotoVideoAudioService.pickAudioFile(),
      };
      if (picked == null) {
        if (wasPlaying) play();
        return;
      }
      await _loadAudioTrack(
        path: picked.path,
        name: picked.name,
        autoplay: true,
      );
    } on PlatformException catch (error) {
      final message = switch (error.code) {
        'DRM_PROTECTED' => S.current.videoMusicDrmProtected,
        'NO_AUDIO_TRACK' => S.current.videoMusicNoAudioTrack,
        _ => S.current.videoMusicLoadFailed,
      };
      Get.snackbar(
        S.current.error,
        message,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
      if (wasPlaying) play();
    } catch (_) {
      Get.snackbar(
        S.current.error,
        S.current.videoMusicLoadFailed,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      if (wasPlaying) play();
    } finally {
      isImportingAudio.value = false;
    }
  }

  Future<void> _loadAudioTrack({
    required String path,
    required String name,
    required bool autoplay,
  }) async {
    try {
      await PhotoVideoAudioService.prepare(path);
      selectedAudioPath.value = path;
      selectedAudioName.value = name;
      currentTimeMs.value = 0;
      if (autoplay) {
        play();
      }
    } catch (_) {
      selectedAudioPath.value = null;
      selectedAudioName.value = null;
      Get.snackbar(
        S.current.error,
        S.current.videoMusicLoadFailed,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      if (autoplay) play();
    }
  }

  void removeMusic() {
    selectedAudioPath.value = null;
    selectedAudioName.value = null;
    unawaited(PhotoVideoAudioService.stop());
  }

  Future<void> pickImages() async {
    if (isExporting.value) return;
    final context = Get.context;
    if (context == null) return;

    final wasPlaying = isPlaying.value;
    pause();
    final images = await PhotoPickerView.pick(context);
    if (images.isNotEmpty) {
      _projectId = null;
      _setImages(images);
    } else if (wasPlaying) {
      play();
    }
  }

  Future<void> exportVideo() async {
    if (isExporting.value || clips.isEmpty) return;

    pause();

    String? tempVideoPath;
    try {
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        final granted = await Gal.requestAccess();
        if (!granted) {
          Get.snackbar(
            S.current.permissionError,
            S.current.albumPermissionRequired,
            backgroundColor: Colors.red,
            colorText: Colors.white,
          );
          return;
        }
      }

      isExporting.value = true;
      exportProgress.value = 0;

      tempVideoPath = await PhotoVideoExporter.export(
        clips: clips.toList(),
        aspectRatio: aspectRatio.value,
        audioPath: selectedAudioPath.value,
        onProgress: (progress) => exportProgress.value = progress,
      );

      await Gal.putVideo(tempVideoPath);

      try {
        final saved = await PhotoVideoProjectService.instance
            .saveExportedProject(
              existingProjectId: _projectId,
              aspectRatio: aspectRatio.value,
              clips: clips.toList(),
              audioPath: selectedAudioPath.value,
              audioName: selectedAudioName.value,
            );
        _projectId = saved.id;
        clips.assignAll(saved.clips);
        selectedAudioPath.value = saved.audioPath;
        selectedAudioName.value = saved.audioName;
      } catch (error) {
        debugPrint('Failed to save local video history: $error');
      }

      Get.snackbar(
        S.current.success,
        S.current.videoSavedToAlbum,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
      await ReviewPromptService.recordSuccessfulOperation();
    } catch (error) {
      Get.snackbar(
        S.current.error,
        S.current.videoExportFailed(error.toString()),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isExporting.value = false;
      if (tempVideoPath != null) {
        try {
          final tempFile = File(tempVideoPath);
          if (await tempFile.exists()) {
            await tempFile.delete();
          }
        } catch (_) {}
      }
    }
  }
}
