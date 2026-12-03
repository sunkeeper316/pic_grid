import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pic_grid/model/photo_video_clip.dart';
import 'package:pic_grid/model/photo_video_project.dart';

/// Persists exported photo animation timelines locally so users can reopen any
/// exported video project and adjust its photo order, animations, or durations.
class PhotoVideoProjectService {
  PhotoVideoProjectService._();

  static final PhotoVideoProjectService instance = PhotoVideoProjectService._();

  static const String _rootFolderName = 'video_projects';
  static const String _metadataFileName = 'project.json';

  final ValueNotifier<List<PhotoVideoProject>> projects =
      ValueNotifier<List<PhotoVideoProject>>(const []);

  Future<Directory> _rootDirectory() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final root = Directory('${docsDir.path}/$_rootFolderName');
    if (!await root.exists()) {
      await root.create(recursive: true);
    }
    return root;
  }

  /// Loads all saved local video projects sorted newest-first.
  Future<List<PhotoVideoProject>> loadProjects() async {
    try {
      final root = await _rootDirectory();
      final entries = await root.list().toList();
      final loaded = <PhotoVideoProject>[];

      for (final entity in entries) {
        if (entity is! Directory) continue;
        final metaFile = File('${entity.path}/$_metadataFileName');
        if (!await metaFile.exists()) continue;

        try {
          final decoded = jsonDecode(await metaFile.readAsString());
          if (decoded is! Map<String, dynamic>) continue;
          final project = PhotoVideoProject.fromJson(decoded, entity);
          if (project != null) {
            loaded.add(project);
          }
        } catch (error) {
          debugPrint('Skipping unreadable video project ${entity.path}: $error');
        }
      }

      loaded.sort((a, b) => b.exportedAt.compareTo(a.exportedAt));
      projects.value = List.unmodifiable(loaded);
      return projects.value;
    } catch (error) {
      debugPrint('Failed to load local video projects: $error');
      return projects.value;
    }
  }

  /// Saves (or updates) an exported video's photo sequence, animations,
  /// durations, and aspect ratio into the app's local documents directory.
  Future<PhotoVideoProject> saveExportedProject({
    String? existingProjectId,
    required VideoAspectRatio aspectRatio,
    required List<PhotoVideoClip> clips,
    String? audioPath,
    String? audioName,
  }) async {
    final now = DateTime.now();
    final projectId =
        existingProjectId ?? 'video_${now.millisecondsSinceEpoch}';
    final root = await _rootDirectory();
    final projectDir = Directory('${root.path}/$projectId');
    if (!await projectDir.exists()) {
      await projectDir.create(recursive: true);
    }

    final relativeFileNames = <String>[];
    final persistedClips = <PhotoVideoClip>[];

    for (var i = 0; i < clips.length; i++) {
      final clip = clips[i];
      final sourceFile = File(clip.image.path);
      final ext = _extractExtension(clip.image.path, fallback: '.jpg');
      final targetFileName = 'clip_$i$ext';
      final targetPath = '${projectDir.path}/$targetFileName';

      if (sourceFile.path != targetPath) {
        await sourceFile.copy(targetPath);
      }

      relativeFileNames.add(targetFileName);
      persistedClips.add(clip.copyWith(image: XFile(targetPath)));
    }

    String? audioFileName;
    String? persistedAudioPath;
    String? persistedAudioName;
    if (audioPath != null && audioPath.isNotEmpty) {
      final sourceAudio = File(audioPath);
      if (await sourceAudio.exists()) {
        final ext = _extractExtension(audioPath, fallback: '.mp3');
        audioFileName = 'audio$ext';
        persistedAudioPath = '${projectDir.path}/$audioFileName';
        if (sourceAudio.path != persistedAudioPath) {
          await sourceAudio.copy(persistedAudioPath);
        }
        persistedAudioName = (audioName != null && audioName.isNotEmpty)
            ? audioName
            : audioFileName;
      }
    }

    final project = PhotoVideoProject(
      id: projectId,
      exportedAt: now,
      aspectRatio: aspectRatio,
      clips: persistedClips,
      audioPath: persistedAudioPath,
      audioName: persistedAudioName,
    );

    final metaFile = File('${projectDir.path}/$_metadataFileName');
    await metaFile.writeAsString(
      jsonEncode(
        project.toJson(relativeFileNames, audioFileName: audioFileName),
      ),
      flush: true,
    );

    // Clean up obsolete files left behind by an earlier save of the same
    // project.
    final keepFiles = <String>{
      _metadataFileName,
      ...relativeFileNames,
      if (audioFileName != null) audioFileName,
    };
    await for (final entity in projectDir.list()) {
      if (entity is File) {
        final name = entity.uri.pathSegments.isNotEmpty
            ? entity.uri.pathSegments.last
            : '';
        if (!keepFiles.contains(name)) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    }

    await loadProjects();
    return project;
  }

  Future<void> deleteProject(String projectId) async {
    try {
      final root = await _rootDirectory();
      final projectDir = Directory('${root.path}/$projectId');
      if (await projectDir.exists()) {
        await projectDir.delete(recursive: true);
      }
    } catch (error) {
      debugPrint('Failed to delete video project $projectId: $error');
    }
    await loadProjects();
  }

  String _extractExtension(String path, {required String fallback}) {
    final lastSlash = path.lastIndexOf(Platform.pathSeparator);
    final fileName = lastSlash >= 0 ? path.substring(lastSlash + 1) : path;
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex > 0 && dotIndex < fileName.length - 1) {
      final ext = fileName.substring(dotIndex).toLowerCase();
      if (ext.length <= 6 && RegExp(r'^\.[a-z0-9]+$').hasMatch(ext)) {
        return ext;
      }
    }
    return fallback;
  }
}
