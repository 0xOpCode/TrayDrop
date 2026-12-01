import 'package:flutter/material.dart';
import 'package:traydrop/features/home/domain/home_models.dart';
import 'package:traydrop/theme/app_theme.dart';

/// Displays a folder summary card with icon, count, recency, and sync badge.
class FolderCard extends StatelessWidget {
  const FolderCard({
    required this.folder,
    required this.onToggleAutoSync,
    super.key,
  });

  final FolderSummary folder;
  final Future<void> Function(bool enabled) onToggleAutoSync;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final AppSpacingTokens spacing = AppSpacingTokens.of(context);
    final Color accentColor = _parseHexColor(
      folder.colorHex,
      fallback: isDark ? AppColors.darkAccent : AppColors.lightAccent,
    );
    final Color mutedColor =
        isDark ? AppColors.darkMutedInk : AppColors.lightMutedInk;
    final String fileLabel =
        folder.fileCount == 1 ? '1 file' : '${folder.fileCount} files';

    return Container(
      padding: EdgeInsets.all(spacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkOutline : AppColors.lightOutline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _mapIcon(folder.iconName),
                  color: accentColor,
                  size: 20,
                ),
              ),
              Text(
                _formatLastUsed(folder.lastUsedAt),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: mutedColor,
                ),
              ),
            ],
          ),
          SizedBox(height: spacing.sm),
          Text(
            folder.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            fileLabel,
            style: theme.textTheme.bodySmall?.copyWith(
              color: mutedColor,
            ),
          ),
          SizedBox(height: spacing.sm),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () async {
              await _showAutoSyncSheet(context);
            },
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.sm,
                vertical: spacing.xs,
              ),
              decoration: BoxDecoration(
                color: folder.autoSyncEnabled
                    ? AppColors.statusServing.withValues(alpha: 0.14)
                    : mutedColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                folder.autoSyncEnabled ? 'Auto-Sync: ON' : 'Auto-Sync: OFF',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: folder.autoSyncEnabled
                      ? AppColors.statusServing
                      : mutedColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAutoSyncSheet(BuildContext context) async {
    final bool nextEnabled = !folder.autoSyncEnabled;
    await showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        final ThemeData theme = Theme.of(sheetContext);
        final AppSpacingTokens spacing = AppSpacingTokens.of(sheetContext);
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.all(spacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  nextEnabled
                      ? 'Enable LAN Auto-Sync?'
                      : 'Disable LAN Auto-Sync?',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: spacing.sm),
                Text(
                  nextEnabled
                      ? 'TrayDrop will sync "${folder.name}" automatically when your laptop is serving on the local network.'
                      : 'TrayDrop will pause automatic LAN syncing for "${folder.name}". Existing files remain intact.',
                  style: theme.textTheme.bodyMedium,
                ),
                SizedBox(height: spacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    TextButton(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                      },
                      child: const Text('Cancel'),
                    ),
                    SizedBox(width: spacing.sm),
                    FilledButton(
                      onPressed: () async {
                        await onToggleAutoSync(nextEnabled);
                        if (!sheetContext.mounted) {
                          return;
                        }
                        Navigator.of(sheetContext).pop();
                      },
                      child: Text(nextEnabled ? 'Enable' : 'Disable'),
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

  IconData _mapIcon(String iconName) {
    switch (iconName) {
      case 'image':
      case 'photo':
        return Icons.photo_library_outlined;
      case 'description':
      case 'document':
        return Icons.description_outlined;
      case 'receipt':
        return Icons.receipt_long_outlined;
      case 'work':
        return Icons.work_outline;
      case 'star':
        return Icons.star_outline;
      case 'download':
        return Icons.download_outlined;
      case 'music':
        return Icons.music_note_outlined;
      case 'video':
        return Icons.movie_outlined;
      default:
        return Icons.folder_outlined;
    }
  }

  Color _parseHexColor(String hex, {required Color fallback}) {
    final String cleaned = hex.replaceFirst('#', '').trim();
    if (cleaned.length != 6) {
      return fallback;
    }
    final int? value = int.tryParse('FF$cleaned', radix: 16);
    if (value == null) {
      return fallback;
    }
    return Color(value);
  }

  String _formatLastUsed(DateTime lastUsedAt) {
    final Duration diff = DateTime.now().difference(lastUsedAt);
    if (diff.inHours < 1) {
      return 'Today';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    }
    if (diff.inDays == 1) {
      return 'Yesterday';
    }
    return '${diff.inDays}d ago';
  }
}
