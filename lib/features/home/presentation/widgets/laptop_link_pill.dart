import 'package:flutter/material.dart';
import 'package:traydrop/features/home/domain/home_models.dart';
import 'package:traydrop/theme/app_theme.dart';

class LaptopLinkPill extends StatelessWidget {
  const LaptopLinkPill({
    super.key,
    required this.status,
  });

  final LaptopLinkStatus status;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color background =
        isDark ? const Color(0xFF1C1B19) : const Color(0xFFF0EEE6);
    final Color border =
        isDark ? AppColors.darkOutline : AppColors.lightOutline;
    final Color ink = isDark ? AppColors.darkInk : AppColors.lightInk;

    final (String label, Color dotColor) = switch (status) {
      LaptopLinkStatus.idle => (
          'Linux Laptop \u00b7 Ready',
          isDark ? AppColors.darkAccent : AppColors.lightAccent,
        ),
      LaptopLinkStatus.servingOnLan => (
          'Serving on LAN',
          isDark ? AppColors.statusServingDark : AppColors.statusServing,
        ),
      LaptopLinkStatus.paused => (
          'Session paused',
          AppColors.statusPaused,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.monoMeta(ink).copyWith(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
