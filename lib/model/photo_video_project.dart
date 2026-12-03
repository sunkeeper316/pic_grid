import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:pic_grid/model/photo_video_clip.dart';

/// Persisted record of an exported photo animation video, preserving the exact
/// photo order, per-clip animations, durations, speeds, and aspect ratio so the
/// user can reopen and re-edit it later.
class PhotoVideoProject {
  const PhotoVideoProject({
    required this.id,
    required this.exportedAt,
    required this.aspectRatio,
    required this.clips,
    this.audioPath,
    this.audioName,
  });

  final String id;
  final DateTime exportedAt;
  final VideoAspectRatio aspectRatio;
  final List<PhotoVideoClip> clips;
  final String? audioPath;
  final String? audioName;

  int get totalDurationMs =>
      clips.fold<int>(0, (sum, clip) => sum + clip.durationMs);

  String? get coverImagePath =>
      clips.isNotEmpty ? clips.first.image.path : null;

  Map<String, dynamic> toJson(
    List<String> relativeFileNames, {
    String? audioFileName,
  }) {
    return {
      'id': id,
      'exportedAt': exportedAt.toIso8601String(),
      'aspectRatio': aspectRatio.name,
      'audioFileName': audioFileName,
      'audioName': audioName,
      'clips': [
        for (var i = 0; i < clips.length; i++)
          {
            'fileName': relativeFileNames[i],
            'animation': clips[i].animation.id,
            'durationMs': clips[i].durationMs,
            'transitionMs': clips[i].transitionMs,
          },
      ],
    };
  }

  /// Resolves relative clip filenames against [projectDir] so saved projects
  /// survive iOS container path changes across app updates.
  static PhotoVideoProject? fromJson(
    Map<String, dynamic> json,
    Directory projectDir,
  ) {
    final id = json['id'] as String?;
    final exportedAtRaw = json['exportedAt'] as String?;
    final rawClips = json['clips'] as List<dynamic>?;
    if (id == null || id.isEmpty || exportedAtRaw == null || rawClips == null) {
      return null;
    }

    final exportedAt = DateTime.tryParse(exportedAtRaw);
    if (exportedAt == null) return null;

    final aspectRatio = VideoAspectRatio.fromName(
      json['aspectRatio'] as String?,
    );

    final clips = <PhotoVideoClip>[];
    for (final raw in rawClips) {
      if (raw is! Map) continue;
      final fileName = raw['fileName'] as String?;
      if (fileName == null || fileName.isEmpty) continue;
      final file = File('${projectDir.path}/$fileName');
      if (!file.existsSync()) continue;

      final durationMs =
          (raw['durationMs'] as num?)?.toInt() ??
          PhotoVideoClip.defaultDurationMs;
      final transitionMs =
          (raw['transitionMs'] as num?)?.toInt() ??
          PhotoVideoClip.defaultTransitionMs;
      final clampedDuration = durationMs.clamp(
        PhotoVideoClip.minDurationMs,
        PhotoVideoClip.maxDurationMs,
      );

      clips.add(
        PhotoVideoClip(
          image: XFile(file.path),
          animation: PhotoAnimationType.fromId(raw['animation'] as String?),
          durationMs: clampedDuration,
          transitionMs: transitionMs.clamp(0, clampedDuration),
        ),
      );
    }

    if (clips.isEmpty) return null;

    String? audioPath;
    final audioFileName = json['audioFileName'] as String?;
    if (audioFileName != null && audioFileName.isNotEmpty) {
      final audioFile = File('${projectDir.path}/$audioFileName');
      if (audioFile.existsSync()) {
        audioPath = audioFile.path;
      }
    }
    final audioName = audioPath != null
        ? (json['audioName'] as String?) ?? audioFileName
        : null;

    return PhotoVideoProject(
      id: id,
      exportedAt: exportedAt,
      aspectRatio: aspectRatio,
      clips: clips,
      audioPath: audioPath,
      audioName: audioName,
    );
  }
}
