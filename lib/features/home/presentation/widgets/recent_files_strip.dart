import 'package:flutter/material.dart';
import 'package:traydrop/features/home/domain/home_models.dart';
import 'package:traydrop/features/home/presentation/widgets/editorial_artwork.dart';
import 'package:traydrop/theme/app_theme.dart';

class RecentFilesStrip extends StatelessWidget {
  const RecentFilesStrip({
    super.key,
    required this.files,
  });

  final List<RecentFileItem> files;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color ink = isDark ? AppColors.darkInk : AppColors.lightInk;
    final Color mutedInk =
        isDark ? AppColors.darkMutedInk : AppColors.lightMutedInk;
    final Color outline =
        isDark ? AppColors.darkOutline : AppColors.lightOutline;

    if (files.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: outline),
        ),
        child: Text(
          'No recent drops yet',
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 13,
            color: mutedInk,
          ),
        ),
      );
    }

    return Column(
      children: <Widget>[
        for (int i = 0; i < files.length; i++) ...<Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: <Widget>[
                EditorialDocGlyph(inkColor: ink),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        files[i].displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.monoMeta(ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_formatSize(files[i].sizeBytes)} \u00b7 '
                        '${_formatRelativeTime(files[i].createdAt)}',
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 12,
                          color: mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (i < files.length - 1)
            Divider(height: 1, thickness: 1, color: outline),
        ],
      ],
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }
    final double kb = bytes / 1024;
    if (kb < 1024) {
      return '${kb.toStringAsFixed(0)} KB';
    }
    final double mb = kb / 1024;
    return '${mb.toStringAsFixed(1)} MB';
  }

  String _formatRelativeTime(DateTime createdAt) {
    final Duration diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) {
      return 'just now';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    }
    return '${diff.inDays}d ago';
  }
}
