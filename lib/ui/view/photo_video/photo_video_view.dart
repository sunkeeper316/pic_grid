import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pic_grid/generated/l10n.dart';
import 'package:pic_grid/model/photo_video_clip.dart';
import 'package:pic_grid/resource/values/app_colors.dart';
import 'package:pic_grid/ui/view/photo_video/photo_video_view_controller.dart';

class PhotoVideoView extends GetView<PhotoVideoViewController> {
  const PhotoVideoView({super.key});

  Future<bool> _confirmDiscard(BuildContext context) async {
    if (controller.isExporting.value) return false;
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.of(dialogContext).videoDiscardTitle),
        content: Text(S.of(dialogContext).videoDiscardMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(S.of(dialogContext).editorKeepEditing),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(S.of(dialogContext).editorDiscardAndLeave),
          ),
        ],
      ),
    );
    return shouldLeave ?? false;
  }

  Future<void> _confirmReselectPhotos(BuildContext context) async {
    if (controller.isExporting.value) return;
    final shouldReselect = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.of(dialogContext).videoReselectTitle),
        content: Text(S.of(dialogContext).videoReselectMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(S.of(dialogContext).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(S.of(dialogContext).editorReselectPhotos),
          ),
        ],
      ),
    );
    if (shouldReselect == true) {
      await controller.pickImages();
    }
  }

  void _showAspectRatioSettings(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                S.of(sheetContext).canvasAspectRatio,
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              const SizedBox(height: 18),
              Obx(
                () => Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: VideoAspectRatio.values.map((ratio) {
                    return ChoiceChip(
                      avatar: Icon(
                        ratio == VideoAspectRatio.square1x1
                            ? Icons.crop_square
                            : ratio == VideoAspectRatio.landscape16x9
                            ? Icons.crop_landscape
                            : Icons.crop_portrait,
                      ),
                      label: Text(ratio.label),
                      selected: controller.aspectRatio.value == ratio,
                      onSelected: (_) => controller.setAspectRatio(ratio),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMusicSourceSheet(BuildContext context) {
    if (controller.isExporting.value || controller.isImportingAudio.value) return;
    final s = S.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.lightGary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  s.videoMusicSourceTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _buildMusicSourceTile(
                context: sheetContext,
                icon: Icons.video_library_rounded,
                iconColor: AppColors.darkBlueGreen,
                title: s.videoMusicFromVideo,
                subtitle: s.videoMusicFromVideoSubtitle,
                source: MusicImportSource.video,
              ),
              _buildMusicSourceTile(
                context: sheetContext,
                icon: Icons.library_music_rounded,
                iconColor: AppColors.primaryColor,
                title: s.videoMusicFromLibrary,
                subtitle: s.videoMusicFromLibrarySubtitle,
                source: MusicImportSource.musicLibrary,
              ),
              _buildMusicSourceTile(
                context: sheetContext,
                icon: Icons.folder_open_rounded,
                iconColor: AppColors.blueGreen,
                title: s.videoMusicFromFiles,
                subtitle: s.videoMusicFromFilesSubtitle,
                source: MusicImportSource.files,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMusicSourceTile({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required MusicImportSource source,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: Colors.white60, fontSize: 12),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: Colors.white38,
      ),
      onTap: () {
        Navigator.of(context).pop();
        controller.importMusic(source);
      },
    );
  }

  void _showClipEditorSheet(BuildContext context, int initialIndex) {
    if (controller.isExporting.value || controller.clips.isEmpty) return;
    final clampedIndex = initialIndex.clamp(0, controller.clips.length - 1);
    controller.startEditingClip(clampedIndex);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      barrierColor: Colors.black26,
      backgroundColor: AppColors.lightGary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => _ClipEditorBottomSheet(
        controller: controller,
        initialIndex: clampedIndex,
      ),
    ).whenComplete(controller.stopEditingClip);
  }

  String _formatTime(int ms) {
    final totalSeconds = (ms / 1000).floor();
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Obx(() {
      final exporting = controller.isExporting.value;
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          if (await _confirmDiscard(context) && context.mounted) {
            Get.back();
          }
        },
        child: Stack(
          children: [
            Scaffold(
              backgroundColor: AppColors.darkGary,
              appBar: AppBar(
                backgroundColor: AppColors.darkGary,
                foregroundColor: Colors.white,
                elevation: 0,
                title: Text(s.videoEditorTitle),
                actions: [
                  IconButton(
                    icon: Icon(
                      Icons.music_note_rounded,
                      color: controller.selectedAudioPath.value != null
                          ? AppColors.blueGreen
                          : Colors.white,
                    ),
                    tooltip: s.videoMusicTooltip,
                    onPressed: exporting || controller.isImportingAudio.value
                        ? null
                        : () => _showMusicSourceSheet(context),
                  ),
                  IconButton(
                    icon: const Icon(Icons.aspect_ratio),
                    tooltip: s.canvasAspectRatio,
                    onPressed: exporting
                        ? null
                        : () => _showAspectRatioSettings(context),
                  ),
                  IconButton(
                    icon: const Icon(Icons.shuffle),
                    tooltip: s.videoRandomizeTooltip,
                    onPressed: exporting
                        ? null
                        : controller.randomizeAnimations,
                  ),
                  IconButton(
                    icon: const Icon(Icons.photo_library_outlined),
                    tooltip: s.pickerTitle,
                    onPressed: exporting
                        ? null
                        : () => _confirmReselectPhotos(context),
                  ),
                  IconButton(
                    icon: const Icon(Icons.save_alt),
                    tooltip: s.videoExportTooltip,
                    onPressed: exporting || controller.clips.isEmpty
                        ? null
                        : controller.exportVideo,
                  ),
                ],
              ),
              body: SafeArea(
                top: false,
                child: Column(
                  children: [
                    Expanded(child: _buildPreviewStage(context)),
                    _buildTimelinePanel(context),
                  ],
                ),
              ),
            ),
            if (exporting) _buildExportOverlay(context),
          ],
        ),
      );
    });
  }

  Widget _buildPreviewStage(BuildContext context) {
    return Obx(() {
      final clips = controller.clips;
      if (clips.isEmpty) {
        return Center(
          child: Text(
            S.of(context).editorPhotoSelectionRequired,
            style: const TextStyle(color: Colors.white70),
          ),
        );
      }

      final ratio = controller.aspectRatio.value;
      final timeMs = controller.currentTimeMs.value;
      final resolved = controller.resolveClipAt(timeMs);
      final activeIndex = resolved.index;
      final activeClip = clips[activeIndex];
      final progress = activeClip.transitionMs > 0
          ? (resolved.localMs / activeClip.transitionMs).clamp(0.0, 1.0)
          : 1.0;
      final transform = PhotoFrameTransform.evaluate(
        activeClip.animation,
        progress,
      );
      final isPlaying = controller.isPlaying.value;

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Center(
          child: AspectRatio(
            aspectRatio: ratio.value,
            child: GestureDetector(
              onTap: controller.togglePlayback,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ColoredBox(
                  color: Colors.black,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final height = constraints.maxHeight;
                      final dx = transform.dxFraction * width;
                      final dy = transform.dyFraction * height;

                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          if (activeIndex > 0 && progress < 1.0)
                            _buildPhotoImage(clips[activeIndex - 1]),
                          Opacity(
                            opacity: transform.opacity,
                            child: Transform.translate(
                              offset: Offset(dx, dy),
                              child: Transform.scale(
                                scale: transform.scale,
                                child: _buildPhotoImage(activeClip),
                              ),
                            ),
                          ),
                          if (!isPlaying)
                            Center(
                              child: Container(
                                width: 56,
                                height: 56,
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 36,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildPhotoImage(PhotoVideoClip clip) {
    return Image.file(
      File(clip.image.path),
      key: ValueKey(clip.image.path),
      fit: BoxFit.cover,
      gaplessPlayback: true,
      cacheWidth: 1080,
      errorBuilder: (_, _, _) => const ColoredBox(color: Colors.black),
    );
  }

  Widget _buildTimelinePanel(BuildContext context) {
    final s = S.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.lightGary,
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Obx(() {
        final clips = controller.clips;
        final totalMs = controller.totalDurationMs;
        final timeMs = controller.currentTimeMs.value;
        final activeIndex = clips.isEmpty
            ? -1
            : controller.resolveClipAt(timeMs).index;
        final isPlaying = controller.isPlaying.value;
        final audioName = controller.selectedAudioName.value;
        final hasAudio = controller.selectedAudioPath.value != null;
        final importingAudio = controller.isImportingAudio.value;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildMusicBar(
              context,
              hasAudio: hasAudio,
              audioName: audioName,
              importingAudio: importingAudio,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                IconButton(
                  onPressed: clips.isEmpty ? null : controller.togglePlayback,
                  color: Colors.white,
                  iconSize: 28,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  icon: Icon(
                    isPlaying
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_filled_rounded,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _formatTime(timeMs),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: AppColors.darkBlueGreen,
                      inactiveTrackColor: Colors.white24,
                      thumbColor: Colors.white,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6,
                      ),
                      trackHeight: 3,
                    ),
                    child: Slider(
                      value: totalMs > 0
                          ? timeMs.clamp(0, totalMs).toDouble()
                          : 0,
                      max: totalMs > 0 ? totalMs.toDouble() : 1,
                      onChanged: totalMs > 0
                          ? (value) => controller.seekToMs(value.round())
                          : null,
                    ),
                  ),
                ),
                Text(
                  _formatTime(totalMs),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  s.videoTimelineTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                if (clips.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Text(
                    '${activeIndex + 1}/${clips.length}',
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ],
                const Spacer(),
                TextButton.icon(
                  onPressed:
                      controller.isExporting.value ||
                          clips.isEmpty ||
                          activeIndex < 0
                      ? null
                      : () => _showClipEditorSheet(context, activeIndex),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: AppColors.darkBlueGreen.withValues(
                      alpha: 0.25,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.tune, size: 15),
                  label: Text(
                    s.videoEditClipButton,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(width: 6),
                TextButton.icon(
                  onPressed: controller.isExporting.value || clips.isEmpty
                      ? null
                      : controller.randomizeAnimations,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.blueGreen,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.shuffle, size: 16),
                  label: Text(
                    s.videoRandomizeTooltip,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 88,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: clips.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final clip = clips[index];
                  final selected = index == activeIndex;
                  return _TimelineClipTile(
                    clip: clip,
                    orderNumber: index + 1,
                    isActive: selected,
                    animationLabel: clip.animation.label(s),
                    durationLabel:
                        '${(clip.durationMs / 1000).toStringAsFixed(1)}s',
                    onTap: () {
                      if (selected) {
                        _showClipEditorSheet(context, index);
                      } else {
                        controller.seekToClip(index);
                      }
                    },
                  );
                },
              ),
            ),
            if (clips.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                s.videoTimelineEditHint,
                style: const TextStyle(color: Colors.white54, fontSize: 11),
              ),
            ],
          ],
        );
      }),
    );
  }

  Widget _buildMusicBar(
    BuildContext context, {
    required bool hasAudio,
    required String? audioName,
    required bool importingAudio,
  }) {
    final s = S.of(context);
    final disabled = controller.isExporting.value || importingAudio;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.darkGary,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hasAudio
              ? AppColors.darkBlueGreen.withValues(alpha: 0.7)
              : Colors.white12,
        ),
      ),
      child: Row(
        children: [
          if (importingAudio)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.blueGreen,
              ),
            )
          else
            Icon(
              Icons.music_note_rounded,
              size: 16,
              color: hasAudio ? AppColors.blueGreen : Colors.white60,
            ),
          const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: disabled ? null : () => _showMusicSourceSheet(context),
              behavior: HitTestBehavior.opaque,
              child: Text(
                importingAudio
                    ? s.videoMusicImporting
                    : hasAudio
                    ? (audioName ?? s.videoMusicTooltip)
                    : s.videoImportMusic,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: hasAudio ? Colors.white : Colors.white70,
                  fontSize: 12,
                  fontWeight: hasAudio ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ),
          if (!importingAudio && hasAudio) ...[
            TextButton(
              onPressed: disabled ? null : () => _showMusicSourceSheet(context),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.blueGreen,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                s.videoChangeMusic,
                style: const TextStyle(fontSize: 11),
              ),
            ),
            IconButton(
              onPressed: disabled ? null : controller.removeMusic,
              tooltip: s.videoRemoveMusic,
              icon: const Icon(Icons.close_rounded, size: 16),
              color: Colors.white60,
              padding: const EdgeInsets.only(left: 2),
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            ),
          ] else if (!importingAudio)
            GestureDetector(
              onTap: disabled ? null : () => _showMusicSourceSheet(context),
              child: const Icon(
                Icons.add_circle_outline_rounded,
                size: 18,
                color: AppColors.blueGreen,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildExportOverlay(BuildContext context) {
    final s = S.of(context);
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black54,
        child: Center(
          child: Obx(() {
            final progress = controller.exportProgress.value;
            final percent = (progress * 100).round().clamp(0, 100);
            return Container(
              width: 240,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.lightGary,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(
                    color: AppColors.darkBlueGreen,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    percent > 0
                        ? s.videoExportProgress(percent)
                        : s.videoExporting,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress > 0 ? progress : null,
                      minHeight: 6,
                      backgroundColor: Colors.white24,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.darkBlueGreen,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _TimelineClipTile extends StatelessWidget {
  const _TimelineClipTile({
    required this.clip,
    required this.orderNumber,
    required this.isActive,
    required this.animationLabel,
    required this.durationLabel,
    required this.onTap,
  });

  final PhotoVideoClip clip;
  final int orderNumber;
  final bool isActive;
  final String animationLabel;
  final String durationLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: 86,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isActive ? AppColors.darkBlueGreen : Colors.white24,
            width: isActive ? 2.5 : 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.file(
                File(clip.image.path),
                fit: BoxFit.cover,
                cacheWidth: 240,
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: Colors.black26),
              ),
              Positioned(
                top: 4,
                left: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.darkBlueGreen
                        : Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '$orderNumber',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    durationLabel,
                    style: const TextStyle(color: Colors.white, fontSize: 9),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  color: Colors.black.withValues(alpha: 0.68),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 3,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(clip.animation.icon, size: 11, color: Colors.white),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          animationLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClipEditorBottomSheet extends StatefulWidget {
  const _ClipEditorBottomSheet({
    required this.controller,
    required this.initialIndex,
  });

  final PhotoVideoViewController controller;
  final int initialIndex;

  @override
  State<_ClipEditorBottomSheet> createState() => _ClipEditorBottomSheetState();
}

class _ClipEditorBottomSheetState extends State<_ClipEditorBottomSheet> {
  late int _clipIndex;

  @override
  void initState() {
    super.initState();
    _clipIndex = widget.initialIndex;
  }

  void _switchClip(int nextIndex) {
    final total = widget.controller.clips.length;
    if (nextIndex < 0 || nextIndex >= total) return;
    setState(() => _clipIndex = nextIndex);
    widget.controller.startEditingClip(nextIndex);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return SafeArea(
      top: false,
      child: Obx(() {
        final clips = widget.controller.clips;
        if (clips.isEmpty || _clipIndex >= clips.length) {
          return const SizedBox.shrink();
        }
        final clip = clips[_clipIndex];
        final durationSec = clip.durationMs / 1000.0;
        final isAnimated = clip.animation != PhotoAnimationType.none;

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Image.file(
                        File(clip.image.path),
                        fit: BoxFit.cover,
                        cacheWidth: 160,
                        errorBuilder: (_, _, _) =>
                            const ColoredBox(color: Colors.black26),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.videoClipIndexTitle(_clipIndex + 1),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${clip.animation.label(s)} · '
                          '${s.videoClipDurationSeconds(durationSec.toStringAsFixed(1))}',
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _clipIndex > 0
                        ? () => _switchClip(_clipIndex - 1)
                        : null,
                    color: Colors.white,
                    disabledColor: Colors.white24,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Text(
                    '${_clipIndex + 1}/${clips.length}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  IconButton(
                    onPressed: _clipIndex < clips.length - 1
                        ? () => _switchClip(_clipIndex + 1)
                        : null,
                    color: Colors.white,
                    disabledColor: Colors.white24,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                s.videoClipAnimationLabel,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PhotoAnimationType.values.map((type) {
                  final selected = clip.animation == type;
                  return ChoiceChip(
                    avatar: Icon(
                      type.icon,
                      size: 16,
                      color: selected ? Colors.white : Colors.white70,
                    ),
                    label: Text(
                      type.label(s),
                      style: TextStyle(
                        color: selected ? Colors.white : Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    selected: selected,
                    showCheckmark: false,
                    backgroundColor: AppColors.darkGary,
                    selectedColor: AppColors.darkBlueGreen,
                    side: BorderSide(
                      color: selected
                          ? AppColors.darkBlueGreen
                          : Colors.white24,
                    ),
                    onSelected: (_) =>
                        widget.controller.updateClipAnimation(_clipIndex, type),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Text(
                    s.videoClipDurationLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    s.videoClipDurationSeconds(durationSec.toStringAsFixed(1)),
                    style: const TextStyle(
                      color: AppColors.blueGreen,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: AppColors.darkBlueGreen,
                  inactiveTrackColor: Colors.white24,
                  thumbColor: Colors.white,
                ),
                child: Slider(
                  value: durationSec.clamp(
                    PhotoVideoClip.minDurationMs / 1000.0,
                    PhotoVideoClip.maxDurationMs / 1000.0,
                  ),
                  min: PhotoVideoClip.minDurationMs / 1000.0,
                  max: PhotoVideoClip.maxDurationMs / 1000.0,
                  divisions: 8,
                  onChanged: (seconds) => widget.controller.updateClipDuration(
                    _clipIndex,
                    (seconds * 1000).round(),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    s.videoClipSpeedLabel,
                    style: TextStyle(
                      color: isAnimated ? Colors.white : Colors.white38,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      children: [
                        _buildSpeedChip(
                          label: s.videoSpeedFast,
                          transitionMs: PhotoVideoClip.fastTransitionMs,
                          currentMs: clip.transitionMs,
                          enabled: isAnimated,
                        ),
                        _buildSpeedChip(
                          label: s.videoSpeedNormal,
                          transitionMs: PhotoVideoClip.defaultTransitionMs,
                          currentMs: clip.transitionMs,
                          enabled: isAnimated,
                        ),
                        _buildSpeedChip(
                          label: s.videoSpeedSlow,
                          transitionMs: PhotoVideoClip.slowTransitionMs,
                          currentMs: clip.transitionMs,
                          enabled: isAnimated,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildSpeedChip({
    required String label,
    required int transitionMs,
    required int currentMs,
    required bool enabled,
  }) {
    final selected = enabled && currentMs == transitionMs;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: !enabled
              ? Colors.white30
              : selected
              ? Colors.white
              : Colors.white70,
          fontSize: 12,
        ),
      ),
      selected: selected,
      showCheckmark: false,
      backgroundColor: AppColors.darkGary,
      disabledColor: AppColors.darkGary,
      selectedColor: AppColors.darkBlueGreen,
      side: BorderSide(
        color: selected ? AppColors.darkBlueGreen : Colors.white24,
      ),
      onSelected: enabled
          ? (_) =>
                widget.controller.updateClipTransition(_clipIndex, transitionMs)
          : null,
    );
  }
}
