import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:traydrop/features/updates/application/update_controller.dart';
import 'package:traydrop/features/updates/domain/release_info.dart';
import 'package:traydrop/theme/app_theme.dart';

class UpdatePromptSheet extends ConsumerWidget {
  const UpdatePromptSheet({
    super.key,
    required this.release,
  });

  final ReleaseInfo release;

  static Future<void> show(
    BuildContext context, {
    required ReleaseInfo release,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return UpdatePromptSheet(release: release);
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final UpdateState state = ref.watch(updateControllerProvider);
    final UpdateController controller =
        ref.read(updateControllerProvider.notifier);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color surface = isDark ? AppColors.darkCard : AppColors.lightSurface;
    final Color cardBg =
        isDark ? AppColors.darkCardWarm : AppColors.lightCardWarm;
    final Color ink = isDark ? AppColors.darkInk : AppColors.lightInk;
    final Color mutedInk =
        isDark ? AppColors.darkMutedInk : AppColors.lightMutedInk;
    final Color outline =
        isDark ? AppColors.darkOutline : AppColors.lightOutline;
    final Color accent = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final Color errorColor =
        isDark ? AppColors.statusErrorDark : AppColors.statusError;

    final bool isBusy = state.isDownloading || state.isInstalling;
    final String sizeLabel = release.apkSizeBytes > 0
        ? '${(release.apkSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB'
        : 'APK';

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: outline, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (state.needsInstallPermission) ...<Widget>[
              Text(
                'INSTALL PERMISSION',
                style: AppTypography.monoEyebrow(accent),
              ),
              const SizedBox(height: 8),
              Text(
                'Allow app updates from GitHub',
                style: AppTypography.cardTitle(ink),
              ),
              const SizedBox(height: 8),
              Text(
                'Android requires permission to install updates downloaded '
                'outside the Play Store. Enable it in Settings, then return '
                'to continue.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: mutedInk,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  await controller.openPermissionSettings();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: AppColors.lightSurface,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Open Install Settings'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () {
                  controller.dismissPrompt();
                  Navigator.of(context).pop();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: ink,
                  side: BorderSide(color: outline, width: 1),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Not Now'),
              ),
            ] else ...<Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'UPDATE AVAILABLE',
                    style: AppTypography.monoEyebrow(accent),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: outline, width: 1),
                    ),
                    child: Text(
                      sizeLabel,
                      style: AppTypography.monoEyebrow(mutedInk),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'TrayDrop ${release.tagName}',
                style: AppTypography.cardTitle(ink),
              ),
              if (release.body.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Container(
                  constraints: const BoxConstraints(maxHeight: 180),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: outline, width: 1),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      release.body.trim(),
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: mutedInk,
                      ),
                    ),
                  ),
                ),
              ],
              if (state.errorMessage != null) ...<Widget>[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: errorColor, width: 1),
                  ),
                  child: Text(
                    state.errorMessage!,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: errorColor,
                    ),
                  ),
                ),
              ],
              if (isBusy) ...<Widget>[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: state.isInstalling ? null : state.downloadProgress,
                    minHeight: 6,
                    backgroundColor: outline,
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  state.isInstalling
                      ? 'Preparing installer...'
                      : 'Downloading '
                          '${(state.downloadProgress * 100).round()}%',
                  style: AppTypography.monoMeta(mutedInk),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: isBusy
                    ? null
                    : () async {
                        await controller.downloadAndInstall(
                          fallbackRelease: release,
                        );
                        if (!context.mounted) {
                          return;
                        }
                        final UpdateState next =
                            ref.read(updateControllerProvider);
                        if (next.errorMessage == null &&
                            !next.needsInstallPermission &&
                            !next.shouldPrompt) {
                          Navigator.of(context).pop();
                        }
                      },
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: AppColors.lightSurface,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(isBusy ? 'Updating...' : 'Update Now'),
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isBusy
                          ? null
                          : () async {
                              await controller.snoozeFor24Hours();
                              if (context.mounted) {
                                Navigator.of(context).pop();
                              }
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ink,
                        side: BorderSide(color: outline, width: 1),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Remind Me Later'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextButton(
                      onPressed: isBusy
                          ? null
                          : () async {
                              await controller.skipCurrentTag();
                              if (context.mounted) {
                                Navigator.of(context).pop();
                              }
                            },
                      style: TextButton.styleFrom(
                        foregroundColor: mutedInk,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Skip This Version'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
