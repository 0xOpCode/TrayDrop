import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:traydrop/features/updates/data/update_service.dart';
import 'package:traydrop/features/updates/domain/release_info.dart';

final Provider<UpdateService> updateServiceProvider =
    Provider<UpdateService>((Ref ref) => GitHubUpdateService());

@immutable
class UpdateState {
  const UpdateState({
    this.currentVersion = '0.1.0',
    this.availableRelease,
    this.shouldPrompt = false,
    this.isChecking = false,
    this.isDownloading = false,
    this.isInstalling = false,
    this.downloadProgress = 0.0,
    this.needsInstallPermission = false,
    this.statusMessage,
    this.errorMessage,
  });

  final String currentVersion;
  final ReleaseInfo? availableRelease;
  final bool shouldPrompt;
  final bool isChecking;
  final bool isDownloading;
  final bool isInstalling;
  final double downloadProgress;
  final bool needsInstallPermission;
  final String? statusMessage;
  final String? errorMessage;

  UpdateState copyWith({
    String? currentVersion,
    ReleaseInfo? availableRelease,
    bool clearAvailableRelease = false,
    bool? shouldPrompt,
    bool? isChecking,
    bool? isDownloading,
    bool? isInstalling,
    double? downloadProgress,
    bool? needsInstallPermission,
    String? statusMessage,
    bool clearStatusMessage = false,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return UpdateState(
      currentVersion: currentVersion ?? this.currentVersion,
      availableRelease: clearAvailableRelease
          ? null
          : (availableRelease ?? this.availableRelease),
      shouldPrompt: shouldPrompt ?? this.shouldPrompt,
      isChecking: isChecking ?? this.isChecking,
      isDownloading: isDownloading ?? this.isDownloading,
      isInstalling: isInstalling ?? this.isInstalling,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      needsInstallPermission:
          needsInstallPermission ?? this.needsInstallPermission,
      statusMessage:
          clearStatusMessage ? null : (statusMessage ?? this.statusMessage),
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class UpdateController extends AutoDisposeNotifier<UpdateState> {
  bool _hasCheckedStartup = false;

  @override
  UpdateState build() {
    return const UpdateState();
  }

  UpdateService get _service => ref.read(updateServiceProvider);

  Future<void> checkOnStartup() async {
    if (_hasCheckedStartup) {
      return;
    }
    _hasCheckedStartup = true;

    try {
      final AppVersionInfo info = await _service.getAppInfo();
      state = state.copyWith(currentVersion: info.versionName);

      final DateTime? snoozedUntil = await _service.getSnoozedUntil();
      if (snoozedUntil != null && DateTime.now().isBefore(snoozedUntil)) {
        return;
      }

      final ReleaseInfo? release = await _service.checkForUpdate(
        currentVersion: info.versionName,
      );
      if (release == null) {
        return;
      }

      final String? skippedTag = await _service.getSkippedTag();
      if (skippedTag != null && skippedTag == release.tagName) {
        return;
      }

      state = state.copyWith(
        availableRelease: release,
        shouldPrompt: true,
        clearErrorMessage: true,
        clearStatusMessage: true,
      );
    } on Object {
      // Startup update check is silent on failure.
    }
  }

  Future<void> checkManually() async {
    if (state.isChecking) {
      return;
    }
    state = state.copyWith(
      isChecking: true,
      clearErrorMessage: true,
      clearStatusMessage: true,
    );

    try {
      final AppVersionInfo info = await _service.getAppInfo();
      state = state.copyWith(currentVersion: info.versionName);

      final ReleaseInfo? release = await _service.checkForUpdate(
        currentVersion: info.versionName,
      );
      if (release != null) {
        state = state.copyWith(
          isChecking: false,
          availableRelease: release,
          shouldPrompt: true,
        );
      } else {
        state = state.copyWith(
          isChecking: false,
          clearAvailableRelease: true,
          shouldPrompt: false,
          statusMessage:
              'You are on the latest version (v${info.versionName}).',
        );
      }
    } on Object catch (error) {
      state = state.copyWith(
        isChecking: false,
        errorMessage: 'Failed to check for updates: $error',
      );
    }
  }

  Future<void> downloadAndInstall({ReleaseInfo? fallbackRelease}) async {
    final ReleaseInfo? release = state.availableRelease ?? fallbackRelease;
    if (release == null || state.isDownloading || state.isInstalling) {
      return;
    }

    state = state.copyWith(
      availableRelease: release,
      clearErrorMessage: true,
      clearStatusMessage: true,
    );

    try {
      final bool canInstall = await _service.canRequestPackageInstalls();
      if (!canInstall) {
        state = state.copyWith(needsInstallPermission: true);
        return;
      }

      state = state.copyWith(
        isDownloading: true,
        downloadProgress: 0.0,
        needsInstallPermission: false,
      );

      final String apkPath = await _service.downloadApk(
        release.apkDownloadUrl,
        onProgress: (double progress) {
          state = state.copyWith(downloadProgress: progress);
        },
      );

      state = state.copyWith(
        isDownloading: false,
        isInstalling: true,
        downloadProgress: 1.0,
      );

      final String installStatus = await _service.installApk(apkPath);
      if (installStatus == 'permission_required') {
        state = state.copyWith(
          isInstalling: false,
          needsInstallPermission: true,
        );
        return;
      }

      state = state.copyWith(
        isInstalling: false,
        shouldPrompt: false,
        statusMessage: 'Installing update...',
      );
    } on Object catch (error) {
      state = state.copyWith(
        isDownloading: false,
        isInstalling: false,
        errorMessage: 'Update failed: $error',
      );
    }
  }

  Future<void> openPermissionSettings() async {
    await _service.openInstallPermissionSettings();
    state = state.copyWith(needsInstallPermission: false);
  }

  Future<void> snoozeFor24Hours() async {
    await _service.setSnoozedUntil(
      DateTime.now().add(const Duration(hours: 24)),
    );
    state = state.copyWith(
      shouldPrompt: false,
      clearErrorMessage: true,
    );
  }

  Future<void> skipCurrentTag() async {
    final ReleaseInfo? release = state.availableRelease;
    if (release != null) {
      await _service.setSkippedTag(release.tagName);
    }
    state = state.copyWith(
      shouldPrompt: false,
      clearErrorMessage: true,
    );
  }

  void dismissPrompt() {
    state = state.copyWith(
      shouldPrompt: false,
      clearErrorMessage: true,
    );
  }
}

final AutoDisposeNotifierProvider<UpdateController, UpdateState>
    updateControllerProvider =
    AutoDisposeNotifierProvider<UpdateController, UpdateState>(
  UpdateController.new,
);
