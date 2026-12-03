import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pic_grid/ui/view/grid_collage/grid_collage_view_controller.dart';

/// Persisted local record of an exported grid collage, preserving the exact
/// photo order, aspect ratio, border styling, layout direction, dragged grid
/// proportions, and a rendered cover thumbnail.
class GridCollageProject {
  const GridCollageProject({
    required this.id,
    required this.exportedAt,
    required this.aspectRatio,
    required this.borderWidth,
    required this.borderColor,
    required this.mainPhotoPosition,
    required this.evenLayoutByColumns,
    required this.rowProportions,
    required this.colProportions,
    required this.localProportions,
    required this.images,
    this.coverImagePath,
  });

  final String id;
  final DateTime exportedAt;
  final CollageAspectRatio aspectRatio;
  final double borderWidth;
  final Color borderColor;
  final MainPhotoPosition mainPhotoPosition;
  final bool evenLayoutByColumns;
  final List<double> rowProportions;
  final List<double> colProportions;
  final List<List<double>> localProportions;
  final List<XFile> images;
  final String? coverImagePath;

  String? get thumbnailPath =>
      coverImagePath ?? (images.isNotEmpty ? images.first.path : null);

  Map<String, dynamic> toJson({
    required List<String> imageFileNames,
    String? coverFileName,
  }) {
    return {
      'id': id,
      'exportedAt': exportedAt.toIso8601String(),
      'aspectRatio': aspectRatio.name,
      'borderWidth': borderWidth,
      'borderColor': borderColor.toARGB32(),
      'mainPhotoPosition': mainPhotoPosition.name,
      'evenLayoutByColumns': evenLayoutByColumns,
      'rowProportions': rowProportions,
      'colProportions': colProportions,
      'localProportions': localProportions,
      'imageFileNames': imageFileNames,
      'coverFileName': coverFileName,
    };
  }

  static GridCollageProject? fromJson(
    Map<String, dynamic> json,
    Directory projectDir,
  ) {
    final id = json['id'] as String?;
    final exportedAtRaw = json['exportedAt'] as String?;
    final rawImageNames = json['imageFileNames'] as List<dynamic>?;
    if (id == null ||
        id.isEmpty ||
        exportedAtRaw == null ||
        rawImageNames == null) {
      return null;
    }

    final exportedAt = DateTime.tryParse(exportedAtRaw);
    if (exportedAt == null) return null;

    final images = <XFile>[];
    for (final rawName in rawImageNames) {
      if (rawName is! String || rawName.isEmpty) continue;
      final file = File('${projectDir.path}/$rawName');
      if (!file.existsSync()) continue;
      images.add(XFile(file.path));
    }
    if (images.length < 2) return null;

    final aspectRatio = CollageAspectRatio.values.firstWhere(
      (ratio) => ratio.name == json['aspectRatio'],
      orElse: () => CollageAspectRatio.square,
    );
    final mainPhotoPosition = MainPhotoPosition.values.firstWhere(
      (pos) => pos.name == json['mainPhotoPosition'],
      orElse: () => MainPhotoPosition.left,
    );
    final borderWidth = ((json['borderWidth'] as num?)?.toDouble() ?? 0.0)
        .clamp(0.0, 24.0);
    final borderColorValue = (json['borderColor'] as num?)?.toInt();
    final borderColor = borderColorValue != null
        ? Color(borderColorValue)
        : Colors.white;
    final evenLayoutByColumns = json['evenLayoutByColumns'] as bool? ?? true;

    final rowProportions = _parseDoubleList(json['rowProportions']);
    final colProportions = _parseDoubleList(json['colProportions']);
    final localProportions = _parseNestedDoubleList(json['localProportions']);

    String? coverImagePath;
    final coverFileName = json['coverFileName'] as String?;
    if (coverFileName != null && coverFileName.isNotEmpty) {
      final coverFile = File('${projectDir.path}/$coverFileName');
      if (coverFile.existsSync()) {
        coverImagePath = coverFile.path;
      }
    }

    return GridCollageProject(
      id: id,
      exportedAt: exportedAt,
      aspectRatio: aspectRatio,
      borderWidth: borderWidth,
      borderColor: borderColor,
      mainPhotoPosition: mainPhotoPosition,
      evenLayoutByColumns: evenLayoutByColumns,
      rowProportions: rowProportions,
      colProportions: colProportions,
      localProportions: localProportions,
      images: images,
      coverImagePath: coverImagePath,
    );
  }

  static List<double> _parseDoubleList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.whereType<num>().map((n) => n.toDouble()).toList();
  }

  static List<List<double>> _parseNestedDoubleList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map(_parseDoubleList).toList();
  }
}
