import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:pic_grid/generated/l10n.dart';
import 'package:pic_grid/model/grid_collage_project.dart';
import 'package:pic_grid/model/photo_video_project.dart';
import 'package:pic_grid/resource/values/app_colors.dart';
import 'package:pic_grid/routes/routes.dart';
import 'package:pic_grid/services/grid_collage_project_service.dart';
import 'package:pic_grid/services/photo_video_project_service.dart';
import 'package:pic_grid/ui/view/home/home_view_controller.dart';
import 'package:pic_grid/ui/weiget/primary_button.dart';

class HomeView extends GetView<HomeViewController> {
  const HomeView({super.key});

  Future<void> _confirmDeleteItem(
    BuildContext context,
    _ExportedHistoryItem item,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.of(dialogContext).exportedHistoryDeleteTitle),
        content: Text(S.of(dialogContext).exportedHistoryDeleteMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(S.of(dialogContext).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(S.of(dialogContext).delete),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;

    switch (item) {
      case _CollageHistoryItem(:final project):
        await controller.deleteCollageProject(project);
      case _VideoHistoryItem(:final project):
        await controller.deleteVideoProject(project);
    }
  }

  String _formatDuration(int ms) {
    final totalSeconds = (ms / 1000).round();
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String _formatDateTime(DateTime dt) {
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$month/$day $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final historyListenable = Listenable.merge([
      GridCollageProjectService.instance.projects,
      PhotoVideoProjectService.instance.projects,
    ]);

    return Scaffold(
      backgroundColor: AppColors.darkGary,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white),
            tooltip: S.of(context).homeSettingsTooltip,
            onPressed: () => Get.toNamed(Routes.settingView),
          ),
        ],
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 16,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 32).clamp(
                      0,
                      double.infinity,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // App Logo
                      Center(
                        child: SvgPicture.asset(
                          'assets/Applogo.svg',
                          width: 112,
                          height: 112,
                          placeholderBuilder: (_) => const SizedBox(
                            width: 112,
                            height: 112,
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // App 名稱
                      Text(
                        S.of(context).appTitle,
                        textAlign: TextAlign.center,
                        style: Get.textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          fontSize: 30,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        S.of(context).pickerMinimumHint,
                        textAlign: TextAlign.center,
                        style: Get.textTheme.bodyMedium?.copyWith(
                          color: Colors.white70,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 28),
                      PrimaryButton(
                        text: S.of(context).homePickPhoto,
                        icon: Icons.grid_view_outlined,
                        height: 60,
                        onTap: controller.pickImages,
                      ),
                      const SizedBox(height: 14),
                      PrimaryButton(
                        text: S.of(context).homeCreateVideo,
                        icon: Icons.movie_creation_outlined,
                        height: 60,
                        backgroundColor: AppColors.primaryColorDark,
                        onTap: controller.pickVideoImages,
                      ),
                      ListenableBuilder(
                        listenable: historyListenable,
                        builder: (context, _) {
                          final collageProjects =
                              GridCollageProjectService.instance.projects.value;
                          final videoProjects =
                              PhotoVideoProjectService.instance.projects.value;

                          if (collageProjects.isEmpty &&
                              videoProjects.isEmpty) {
                            return const SizedBox.shrink();
                          }

                          return _buildExportedHistory(
                            context,
                            collageProjects: collageProjects,
                            videoProjects: videoProjects,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          controller.buildLoadingIndicator(),
        ],
      ),
    );
  }

  Widget _buildExportedHistory(
    BuildContext context, {
    required List<GridCollageProject> collageProjects,
    required List<PhotoVideoProject> videoProjects,
  }) {
    final s = S.of(context);
    final totalCount = collageProjects.length + videoProjects.length;

    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(color: Colors.white12, height: 1, thickness: 1),
          const SizedBox(height: 20),
          Row(
            children: [
              const Icon(
                Icons.history_rounded,
                color: Colors.white70,
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                s.exportedHistoryTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Obx(() {
            final activeFilter = controller.historyFilter.value;
            final filteredItems = <_ExportedHistoryItem>[
              if (activeFilter != ExportedHistoryFilter.video)
                for (final p in collageProjects) _CollageHistoryItem(p),
              if (activeFilter != ExportedHistoryFilter.collage)
                for (final p in videoProjects) _VideoHistoryItem(p),
            ]..sort((a, b) => b.exportedAt.compareTo(a.exportedAt));

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _HistoryFilterPill(
                      label: '${s.exportedHistoryFilterAll} ($totalCount)',
                      selected: activeFilter == ExportedHistoryFilter.all,
                      activeColor: Colors.white24,
                      onTap: () =>
                          controller.setHistoryFilter(ExportedHistoryFilter.all),
                    ),
                    _HistoryFilterPill(
                      icon: Icons.grid_view_rounded,
                      label:
                          '${s.exportedHistoryTypeCollage} (${collageProjects.length})',
                      selected: activeFilter == ExportedHistoryFilter.collage,
                      activeColor: AppColors.darkBlueGreen,
                      onTap: () => controller.setHistoryFilter(
                        ExportedHistoryFilter.collage,
                      ),
                    ),
                    _HistoryFilterPill(
                      icon: Icons.movie_creation_rounded,
                      label:
                          '${s.exportedHistoryTypeVideo} (${videoProjects.length})',
                      selected: activeFilter == ExportedHistoryFilter.video,
                      activeColor: AppColors.primaryColorDark,
                      onTap: () => controller.setHistoryFilter(
                        ExportedHistoryFilter.video,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (filteredItems.isEmpty)
                  Container(
                    height: 112,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.lightGary.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Text(
                      s.exportedHistoryCategoryEmpty,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 13,
                      ),
                    ),
                  )
                else
                  SizedBox(
                    height: 168,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: filteredItems.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final item = filteredItems[index];
                        return switch (item) {
                          _CollageHistoryItem(:final project) =>
                            _ExportedProjectCard(
                              thumbnailPath: project.thumbnailPath,
                              typeIcon: Icons.grid_view_rounded,
                              typeLabel: s.exportedHistoryTypeCollage,
                              badgeColor: AppColors.darkBlueGreen,
                              ratioLabel: project.aspectRatio.label,
                              subtitle: s.videoHistoryPhotoCount(
                                project.images.length,
                              ),
                              animationIcons: const [],
                              extraCount: 0,
                              exportedAtLabel: _formatDateTime(
                                project.exportedAt,
                              ),
                              onTap: () =>
                                  controller.openCollageProject(project),
                              onDelete: () => _confirmDeleteItem(context, item),
                            ),
                          _VideoHistoryItem(:final project) =>
                            _ExportedProjectCard(
                              thumbnailPath: project.coverImagePath,
                              typeIcon: Icons.movie_creation_rounded,
                              typeLabel: s.exportedHistoryTypeVideo,
                              badgeColor: AppColors.primaryColorDark,
                              ratioLabel: project.aspectRatio.label,
                              subtitle:
                                  '${s.videoHistoryPhotoCount(project.clips.length)} · '
                                  '${_formatDuration(project.totalDurationMs)}',
                              animationIcons: [
                                if (project.audioPath != null)
                                  Icons.music_note_rounded,
                                ...project.clips
                                    .take(project.audioPath != null ? 4 : 5)
                                    .map((c) => c.animation.icon),
                              ],
                              extraCount:
                                  project.clips.length >
                                      (project.audioPath != null ? 4 : 5)
                                  ? project.clips.length -
                                        (project.audioPath != null ? 4 : 5)
                                  : 0,
                              exportedAtLabel: _formatDateTime(
                                project.exportedAt,
                              ),
                              onTap: () => controller.openVideoProject(project),
                              onDelete: () => _confirmDeleteItem(context, item),
                            ),
                        };
                      },
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _HistoryFilterPill extends StatelessWidget {
  const _HistoryFilterPill({
    this.icon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final IconData? icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? activeColor : AppColors.lightGary,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? Colors.white38 : Colors.white12,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color: selected ? Colors.white : Colors.white60,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.white70,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

sealed class _ExportedHistoryItem {
  const _ExportedHistoryItem();

  DateTime get exportedAt;
}

class _CollageHistoryItem extends _ExportedHistoryItem {
  const _CollageHistoryItem(this.project);

  final GridCollageProject project;

  @override
  DateTime get exportedAt => project.exportedAt;
}

class _VideoHistoryItem extends _ExportedHistoryItem {
  const _VideoHistoryItem(this.project);

  final PhotoVideoProject project;

  @override
  DateTime get exportedAt => project.exportedAt;
}

class _ExportedProjectCard extends StatelessWidget {
  const _ExportedProjectCard({
    required this.thumbnailPath,
    required this.typeIcon,
    required this.typeLabel,
    required this.badgeColor,
    required this.ratioLabel,
    required this.subtitle,
    required this.animationIcons,
    required this.extraCount,
    required this.exportedAtLabel,
    required this.onTap,
    required this.onDelete,
  });

  final String? thumbnailPath;
  final IconData typeIcon;
  final String typeLabel;
  final Color badgeColor;
  final String ratioLabel;
  final String subtitle;
  final List<IconData> animationIcons;
  final int extraCount;
  final String exportedAtLabel;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final thumb = thumbnailPath;
    return Material(
      color: AppColors.lightGary,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 136,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (thumb != null)
                      Image.file(
                        File(thumb),
                        fit: BoxFit.cover,
                        cacheWidth: 320,
                        errorBuilder: (_, _, _) =>
                            const ColoredBox(color: Colors.black26),
                      )
                    else
                      const ColoredBox(color: Colors.black26),
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(typeIcon, size: 11, color: Colors.white),
                            const SizedBox(width: 3),
                            Text(
                              typeLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          ratioLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: onDelete,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white70,
                            size: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (animationIcons.isNotEmpty) ...[
                      Row(
                        children: [
                          for (final icon in animationIcons)
                            Padding(
                              padding: const EdgeInsets.only(right: 3),
                              child: Icon(
                                icon,
                                size: 12,
                                color: AppColors.blueGreen,
                              ),
                            ),
                          if (extraCount > 0)
                            Text(
                              '+$extraCount',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 10,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                    ],
                    Text(
                      exportedAtLabel,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
