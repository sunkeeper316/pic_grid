import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pic_grid/model/grid_collage_project.dart';
import 'package:pic_grid/ui/view/grid_collage/grid_collage_view_controller.dart';

/// Persists exported grid collage configurations locally so users can reopen
/// saved collages from the Home screen and continue editing them.
class GridCollageProjectService {
  GridCollageProjectService._();

  static final GridCollageProjectService instance =
      GridCollageProjectService._();

  static const String _rootFolderName = 'collage_projects';
  static const String _metadataFileName = 'project.json';

  final ValueNotifier<List<GridCollageProject>> projects =
      ValueNotifier<List<GridCollageProject>>(const []);

  Future<Directory> _rootDirectory() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final root = Directory('${docsDir.path}/$_rootFolderName');
    if (!await root.exists()) {
      await root.create(recursive: true);
    }
    return root;
  }

  /// Loads all saved local grid collage projects sorted newest-first.
  Future<List<GridCollageProject>> loadProjects() async {
    try {
      final root = await _rootDirectory();
      final entries = await root.list().toList();
      final loaded = <GridCollageProject>[];

      for (final entity in entries) {
        if (entity is! Directory) continue;
        final metaFile = File('${entity.path}/$_metadataFileName');
        if (!await metaFile.exists()) continue;

        try {
          final decoded = jsonDecode(await metaFile.readAsString());
          if (decoded is! Map<String, dynamic>) continue;
          final project = GridCollageProject.fromJson(decoded, entity);
          if (project != null) {
            loaded.add(project);
          }
        } catch (error) {
          debugPrint(
            'Skipping unreadable collage project ${entity.path}: $error',
          );
        }
      }

      loaded.sort((a, b) => b.exportedAt.compareTo(a.exportedAt));
      projects.value = List.unmodifiable(loaded);
      return projects.value;
    } catch (error) {
      debugPrint('Failed to load local collage projects: $error');
      return projects.value;
    }
  }

  /// Saves (or updates) an exported grid collage along with copies of its
  /// source photos and the rendered cover PNG.
  Future<GridCollageProject> saveExportedProject({
    String? existingProjectId,
    required CollageAspectRatio aspectRatio,
    required double borderWidth,
    required Color borderColor,
    required MainPhotoPosition mainPhotoPosition,
    required bool evenLayoutByColumns,
    required List<double> rowProportions,
    required List<double> colProportions,
    required List<List<double>> localProportions,
    required List<XFile> images,
    Uint8List? coverPngBytes,
  }) async {
    final now = DateTime.now();
    final projectId =
        existingProjectId ?? 'collage_${now.millisecondsSinceEpoch}';
    final root = await _rootDirectory();
    final projectDir = Directory('${root.path}/$projectId');
    if (!await projectDir.exists()) {
      await projectDir.create(recursive: true);
    }

    final stamp = now.millisecondsSinceEpoch;
    final imageFileNames = <String>[];
    final persistedImages = <XFile>[];

    for (var i = 0; i < images.length; i++) {
      final sourceFile = File(images[i].path);
      final ext = _extractExtension(images[i].path);
      final targetName = 'photo_$i$ext';
      final targetPath = '${projectDir.path}/$targetName';

      if (sourceFile.path != targetPath) {
        await sourceFile.copy(targetPath);
      }

      imageFileNames.add(targetName);
      persistedImages.add(XFile(targetPath));
    }

    String? coverFileName;
    String? coverImagePath;
    if (coverPngBytes != null && coverPngBytes.isNotEmpty) {
      coverFileName = 'cover_$stamp.png';
      coverImagePath = '${projectDir.path}/$coverFileName';
      await File(coverImagePath).writeAsBytes(coverPngBytes, flush: true);
    }

    final project = GridCollageProject(
      id: projectId,
      exportedAt: now,
      aspectRatio: aspectRatio,
      borderWidth: borderWidth,
      borderColor: borderColor,
      mainPhotoPosition: mainPhotoPosition,
      evenLayoutByColumns: evenLayoutByColumns,
      rowProportions: List<double>.of(rowProportions),
      colProportions: List<double>.of(colProportions),
      localProportions: localProportions.map(List<double>.of).toList(),
      images: persistedImages,
      coverImagePath: coverImagePath,
    );

    final metaFile = File('${projectDir.path}/$_metadataFileName');
    await metaFile.writeAsString(
      jsonEncode(
        project.toJson(
          imageFileNames: imageFileNames,
          coverFileName: coverFileName,
        ),
      ),
      flush: true,
    );

    // Clean up obsolete files left behind by an earlier save of this project.
    final keepFiles = <String>{
      _metadataFileName,
      ...imageFileNames,
      if (coverFileName != null) coverFileName,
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
      debugPrint('Failed to delete collage project $projectId: $error');
    }
    await loadProjects();
  }

  String _extractExtension(String path) {
    final lastSlash = path.lastIndexOf(Platform.pathSeparator);
    final fileName = lastSlash >= 0 ? path.substring(lastSlash + 1) : path;
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex > 0 && dotIndex < fileName.length - 1) {
      final ext = fileName.substring(dotIndex).toLowerCase();
      if (ext.length <= 6 && RegExp(r'^\.[a-z0-9]+$').hasMatch(ext)) {
        return ext;
      }
    }
    return '.jpg';
  }
}
