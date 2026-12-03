import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pic_grid/generated/l10n.dart';

/// Animation presets applied to each photo clip on the video timeline.
///
/// The [id] strings are shared verbatim with the native iOS and Android video
/// exporters so preview playback matches exported video frames.
enum PhotoAnimationType {
  flyInLeftToRight('flyInLeftToRight', Icons.east),
  flyInRightToLeft('flyInRightToLeft', Icons.west),
  flyInTopToBottom('flyInTopToBottom', Icons.south),
  flyInBottomToTop('flyInBottomToTop', Icons.north),
  zoomIn('zoomIn', Icons.zoom_in),
  zoomOut('zoomOut', Icons.zoom_out),
  none('none', Icons.crop_original);

  const PhotoAnimationType(this.id, this.icon);

  final String id;
  final IconData icon;

  static PhotoAnimationType fromId(String? id) {
    return PhotoAnimationType.values.firstWhere(
      (type) => type.id == id,
      orElse: () => PhotoAnimationType.flyInLeftToRight,
    );
  }

  /// Presets eligible for random assignment (excludes [none]).
  static const List<PhotoAnimationType> animatedValues = [
    flyInLeftToRight,
    flyInRightToLeft,
    flyInTopToBottom,
    flyInBottomToTop,
    zoomIn,
    zoomOut,
  ];

  String label(S s) {
    return switch (this) {
      PhotoAnimationType.flyInLeftToRight => s.videoAnimLeftToRight,
      PhotoAnimationType.flyInRightToLeft => s.videoAnimRightToLeft,
      PhotoAnimationType.flyInTopToBottom => s.videoAnimTopToBottom,
      PhotoAnimationType.flyInBottomToTop => s.videoAnimBottomToTop,
      PhotoAnimationType.zoomIn => s.videoAnimZoomIn,
      PhotoAnimationType.zoomOut => s.videoAnimZoomOut,
      PhotoAnimationType.none => s.videoAnimNone,
    };
  }
}

/// Output aspect ratios whose dimensions are multiples of 16 for H.264 hardware
/// encoder compatibility across iOS and Android devices.
enum VideoAspectRatio {
  portrait9x16('9:16', 720, 1280),
  square1x1('1:1', 1088, 1088),
  landscape16x9('16:9', 1280, 720);

  const VideoAspectRatio(this.label, this.width, this.height);

  final String label;
  final int width;
  final int height;

  double get value => width / height;

  static VideoAspectRatio fromName(String? name) {
    return VideoAspectRatio.values.firstWhere(
      (ratio) => ratio.name == name,
      orElse: () => VideoAspectRatio.portrait9x16,
    );
  }
}

/// Visual transform evaluated at a normalized transition progress [0.0, 1.0].
class PhotoFrameTransform {
  const PhotoFrameTransform({
    required this.dxFraction,
    required this.dyFraction,
    required this.scale,
    required this.opacity,
  });

  static const PhotoFrameTransform resting = PhotoFrameTransform(
    dxFraction: 0,
    dyFraction: 0,
    scale: 1,
    opacity: 1,
  );

  /// Horizontal translation relative to canvas width (-1 = full width left).
  final double dxFraction;

  /// Vertical translation relative to canvas height (-1 = full height up).
  final double dyFraction;

  /// Uniform scale centered on the canvas.
  final double scale;

  /// Opacity in [0.0, 1.0].
  final double opacity;

  /// Evaluates the same cubic ease-out curve used by native video exporters.
  static PhotoFrameTransform evaluate(
    PhotoAnimationType animation,
    double rawProgress,
  ) {
    final t = rawProgress.clamp(0.0, 1.0);
    if (t >= 1.0) return resting;

    final inv = 1.0 - t;
    final eased = 1.0 - inv * inv * inv;
    final remaining = 1.0 - eased;

    return switch (animation) {
      PhotoAnimationType.flyInLeftToRight => PhotoFrameTransform(
        dxFraction: -remaining,
        dyFraction: 0,
        scale: 1,
        opacity: 1,
      ),
      PhotoAnimationType.flyInRightToLeft => PhotoFrameTransform(
        dxFraction: remaining,
        dyFraction: 0,
        scale: 1,
        opacity: 1,
      ),
      PhotoAnimationType.flyInTopToBottom => PhotoFrameTransform(
        dxFraction: 0,
        dyFraction: -remaining,
        scale: 1,
        opacity: 1,
      ),
      PhotoAnimationType.flyInBottomToTop => PhotoFrameTransform(
        dxFraction: 0,
        dyFraction: remaining,
        scale: 1,
        opacity: 1,
      ),
      PhotoAnimationType.zoomIn => PhotoFrameTransform(
        dxFraction: 0,
        dyFraction: 0,
        scale: 0.72 + 0.28 * eased,
        opacity: eased,
      ),
      PhotoAnimationType.zoomOut => PhotoFrameTransform(
        dxFraction: 0,
        dyFraction: 0,
        scale: 1.28 - 0.28 * eased,
        opacity: eased,
      ),
      PhotoAnimationType.none => resting,
    };
  }
}

class PhotoVideoClip {
  const PhotoVideoClip({
    required this.image,
    required this.animation,
    this.durationMs = defaultDurationMs,
    this.transitionMs = defaultTransitionMs,
  });

  static const int defaultDurationMs = 2500;
  static const int minDurationMs = 1000;
  static const int maxDurationMs = 5000;
  static const int defaultTransitionMs = 700;
  static const int fastTransitionMs = 400;
  static const int slowTransitionMs = 1000;

  final XFile image;
  final PhotoAnimationType animation;
  final int durationMs;
  final int transitionMs;

  PhotoVideoClip copyWith({
    XFile? image,
    PhotoAnimationType? animation,
    int? durationMs,
    int? transitionMs,
  }) {
    return PhotoVideoClip(
      image: image ?? this.image,
      animation: animation ?? this.animation,
      durationMs: durationMs ?? this.durationMs,
      transitionMs: transitionMs ?? this.transitionMs,
    );
  }

  Map<String, dynamic> toExportJson() {
    return {
      'path': image.path,
      'animation': animation.id,
      'durationMs': durationMs,
      'transitionMs': transitionMs,
    };
  }

  /// Generates a sequence of clips with randomized animations, avoiding
  /// immediate repeats between adjacent photos for smoother visual variety.
  static List<PhotoVideoClip> buildRandomized(
    List<XFile> images, {
    math.Random? random,
  }) {
    final rng = random ?? math.Random();
    const presets = PhotoAnimationType.animatedValues;
    PhotoAnimationType? previous;

    return images.map((image) {
      final candidates = previous == null || presets.length <= 1
          ? presets
          : presets.where((preset) => preset != previous).toList();
      final chosen = candidates[rng.nextInt(candidates.length)];
      previous = chosen;
      return PhotoVideoClip(image: image, animation: chosen);
    }).toList();
  }
}
