import 'package:flutter/material.dart';
import 'package:traydrop/features/home/domain/home_models.dart';
import 'package:traydrop/features/home/presentation/widgets/editorial_artwork.dart';
import 'package:traydrop/theme/app_theme.dart';

class FolderCard extends StatelessWidget {
  const FolderCard({
    super.key,
    required this.folder,
    required this.onToggleAutoSync,
  });

  final FolderSummary folder;
  final VoidCallback onToggleAutoSync;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color cardColor =
        isDark ? AppColors.darkCard : AppColors.lightCardWarm;
    final Color borderColor =
        isDark ? AppColors.darkOutline : AppColors.lightOutline;
    final Color inkColor = isDark ? AppColors.darkInk : AppColors.lightInk;
    final Color mutedInk =
        isDark ? AppColors.darkMutedInk : AppColors.lightMutedInk;
    final Color servingColor =
        isDark ? AppColors.statusServingDark : AppColors.statusServing;

    final String metadataText = folder.id == 'inbox' && !folder.autoSyncEnabled
        ? '${folder.fileCount} unsorted'
        : folder.autoSyncEnabled
            ? '${folder.fileCount} files \u00b7 Auto-sync'
            : '${folder.fileCount} files \u00b7 Manual';

    return Material(
      color: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          await _showFolderSheet(context);
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              EditorialFolderGlyph(
                iconName: folder.iconName,
                inkColor: inkColor,
              ),
              const SizedBox(height: 12),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      folder.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardTitle(inkColor).copyWith(
                        fontSize: 17,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            metadataText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 13,
                              color: mutedInk,
                            ),
                          ),
                        ),
                        if (folder.autoSyncEnabled) ...<Widget>[
                          const SizedBox(width: 6),
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: servingColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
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

  Future<void> _showFolderSheet(BuildContext context) async {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color surface =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final Color ink = isDark ? AppColors.darkInk : AppColors.lightInk;
    final Color mutedInk =
        isDark ? AppColors.darkMutedInk : AppColors.lightMutedInk;
    final Color accent = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final Color outline =
        isDark ? AppColors.darkOutline : AppColors.lightOutline;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    EditorialFolderGlyph(
                      iconName: folder.iconName,
                      inkColor: ink,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        folder.name,
                        style: AppTypography.cardTitle(ink).copyWith(
                          fontSize: 22,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  folder.autoSyncEnabled
                      ? 'Auto-sync is enabled. New files dropped into '
                          '${folder.name} are served to your paired Linux '
                          'laptop over LAN.'
                      : 'Auto-sync is off. Files in ${folder.name} stay '
                          'local until you enable LAN auto-sync.',
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 14,
                    height: 1.45,
                    color: mutedInk,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ink,
                          side: BorderSide(color: outline),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        child: const Text('Close'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: surface,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          onToggleAutoSync();
                        },
                        child: Text(
                          folder.autoSyncEnabled
                              ? 'Disable Auto-sync'
                              : 'Enable Auto-sync',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
