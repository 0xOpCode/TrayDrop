import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traydrop/features/updates/application/update_controller.dart';
import 'package:traydrop/features/updates/data/update_service.dart';
import 'package:traydrop/features/updates/domain/release_info.dart';
import 'package:traydrop/features/updates/presentation/update_prompt_sheet.dart';
import 'package:traydrop/theme/app_theme.dart';

class _FakeUpdateService implements UpdateService {
  _FakeUpdateService({
    this.latestRelease,
    this.canInstall = true,
  });

  ReleaseInfo? latestRelease;
  bool canInstall;
  DateTime? snoozedUntil;
  String? skippedTag;
  String? installedApkPath;
  bool openedPermissionSettings = false;
  int checkCount = 0;

  @override
  Future<AppVersionInfo> getAppInfo() async => const AppVersionInfo(
        versionName: '0.1.5',
        versionCode: 5,
        cacheDirPath: '/tmp/traydrop_test',
        isSelfInstaller: false,
      );

  @override
  Future<ReleaseInfo?> checkForUpdate({required String currentVersion}) async {
    checkCount += 1;
    return latestRelease;
  }

  @override
  Future<String> downloadApk(
    String url, {
    void Function(double progress)? onProgress,
  }) async {
    onProgress?.call(0.5);
    onProgress?.call(1.0);
    return '/tmp/traydrop_test/TrayDrop-update.apk';
  }

  @override
  Future<bool> canRequestPackageInstalls() async => canInstall;

  @override
  Future<bool> openInstallPermissionSettings() async {
    openedPermissionSettings = true;
    return true;
  }

  @override
  Future<String> installApk(String apkPath) async {
    installedApkPath = apkPath;
    return 'committed';
  }

  @override
  Future<bool> openReleaseUrl(String url) async => true;

  @override
  Future<DateTime?> getSnoozedUntil() async => snoozedUntil;

  @override
  Future<void> setSnoozedUntil(DateTime? until) async {
    snoozedUntil = until;
  }

  @override
  Future<String?> getSkippedTag() async => skippedTag;

  @override
  Future<void> setSkippedTag(String? tag) async {
    skippedTag = tag;
  }
}

ReleaseInfo _sampleRelease({
  String tagName = 'v0.1.9',
  String version = '0.1.9',
}) {
  return ReleaseInfo(
    tagName: tagName,
    version: version,
    body: '- Added auto-updater\n- Fixed LAN discovery',
    apkDownloadUrl: 'https://github.com/0xOpCode/TrayDrop/releases/download/'
        '$tagName/app-arm64-v8a-release.apk',
    apkSizeBytes: 18 * 1024 * 1024,
    htmlUrl: 'https://github.com/0xOpCode/TrayDrop/releases/tag/$tagName',
    publishedAt: DateTime.utc(2026, 12, 16),
  );
}

void main() {
  group('GitHubUpdateService.compareVersions', () {
    test('compares semantic versions numerically', () {
      expect(
        GitHubUpdateService.compareVersions('0.1.12', '0.1.9'),
        greaterThan(0),
      );
      expect(
        GitHubUpdateService.compareVersions('0.1.9', '0.1.12'),
        lessThan(0),
      );
      expect(
        GitHubUpdateService.compareVersions('v0.1.5+5', '0.1.5'),
        equals(0),
      );
    });
  });

  group('GitHubUpdateService.parseReleaseJson', () {
    test('prefers arm64-v8a-release.apk when newer release exists', () {
      final Map<String, Object?> json = <String, Object?>{
        'tag_name': 'v0.1.9',
        'body': 'Release notes',
        'html_url': 'https://github.com/1jehuang/TrayDrop/releases/tag/v0.1.9',
        'published_at': '2026-12-16T10:00:00Z',
        'assets': <Map<String, Object?>>[
          <String, Object?>{
            'name': 'app-armeabi-v7a-release.apk',
            'browser_download_url': 'https://example.com/armeabi.apk',
            'size': 1000,
          },
          <String, Object?>{
            'name': 'app-arm64-v8a-release.apk',
            'browser_download_url': 'https://example.com/arm64.apk',
            'size': 2000,
          },
        ],
      };

      final ReleaseInfo? info = GitHubUpdateService.parseReleaseJson(
        json,
        currentVersion: '0.1.5',
      );

      expect(info, isNotNull);
      expect(info!.tagName, 'v0.1.9');
      expect(info.version, '0.1.9');
      expect(info.apkDownloadUrl, 'https://example.com/arm64.apk');
      expect(info.apkSizeBytes, 2000);
    });

    test('returns null when version <= current or no apk asset', () {
      final Map<String, Object?> olderJson = <String, Object?>{
        'tag_name': 'v0.1.5',
        'assets': <Map<String, Object?>>[
          <String, Object?>{
            'name': 'app-arm64-v8a-release.apk',
            'browser_download_url': 'https://example.com/arm64.apk',
            'size': 2000,
          },
        ],
      };

      expect(
        GitHubUpdateService.parseReleaseJson(
          olderJson,
          currentVersion: '0.1.5',
        ),
        isNull,
      );

      final Map<String, Object?> noApkJson = <String, Object?>{
        'tag_name': 'v0.1.9',
        'assets': <Map<String, Object?>>[
          <String, Object?>{
            'name': 'source.zip',
            'browser_download_url': 'https://example.com/source.zip',
            'size': 500,
          },
        ],
      };

      expect(
        GitHubUpdateService.parseReleaseJson(
          noApkJson,
          currentVersion: '0.1.5',
        ),
        isNull,
      );
    });
  });

  group('UpdateController', () {
    test('checkOnStartup prompts and respects snooze and skip', () async {
      final _FakeUpdateService service = _FakeUpdateService(
        latestRelease: _sampleRelease(),
      );
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          updateServiceProvider.overrideWithValue(service),
        ],
      );
      addTearDown(container.dispose);

      final UpdateController controller =
          container.read(updateControllerProvider.notifier);

      await controller.checkOnStartup();
      expect(container.read(updateControllerProvider).shouldPrompt, isTrue);

      await controller.snoozeFor24Hours();
      expect(container.read(updateControllerProvider).shouldPrompt, isFalse);

      await controller.checkOnStartup();
      expect(container.read(updateControllerProvider).shouldPrompt, isFalse);

      service.snoozedUntil = null;
      await controller.skipCurrentTag();
      await controller.checkOnStartup();
      expect(container.read(updateControllerProvider).shouldPrompt, isFalse);
    });

    test('checkManually bypasses snooze and reports latest', () async {
      final _FakeUpdateService service = _FakeUpdateService(
        latestRelease: null,
      )..snoozedUntil = DateTime.now().add(const Duration(hours: 12));

      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          updateServiceProvider.overrideWithValue(service),
        ],
      );
      addTearDown(container.dispose);

      await container.read(updateControllerProvider.notifier).checkManually();
      final UpdateState state = container.read(updateControllerProvider);
      expect(state.statusMessage, contains('You are on the latest version'));
      expect(service.checkCount, 1);
    });

    test('downloadAndInstall checks permission before installing', () async {
      final _FakeUpdateService service = _FakeUpdateService(
        latestRelease: _sampleRelease(),
        canInstall: false,
      );
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          updateServiceProvider.overrideWithValue(service),
        ],
      );
      addTearDown(container.dispose);

      final UpdateController controller =
          container.read(updateControllerProvider.notifier);
      await controller.checkOnStartup();
      await controller.downloadAndInstall();

      expect(
        container.read(updateControllerProvider).needsInstallPermission,
        isTrue,
      );
      expect(service.installedApkPath, isNull);

      service.canInstall = true;
      await controller.downloadAndInstall();

      expect(
        container.read(updateControllerProvider).needsInstallPermission,
        isFalse,
      );
      expect(
        service.installedApkPath,
        '/tmp/traydrop_test/TrayDrop-update.apk',
      );
    });
  });

  group('UpdatePromptSheet', () {
    testWidgets('renders release details and handles permission prompt flow', (
      WidgetTester tester,
    ) async {
      final _FakeUpdateService service = _FakeUpdateService(
        latestRelease: _sampleRelease(),
        canInstall: false,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            updateServiceProvider.overrideWithValue(service),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: Builder(
                builder: (BuildContext context) {
                  return Center(
                    child: FilledButton(
                      onPressed: () async {
                        await UpdatePromptSheet.show(
                          context,
                          release: _sampleRelease(),
                        );
                      },
                      child: const Text('Open Sheet'),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('TrayDrop v0.1.9'), findsOneWidget);
      expect(find.text('Update Now'), findsOneWidget);
      expect(find.text('Remind Me Later'), findsOneWidget);
      expect(find.text('Skip This Version'), findsOneWidget);

      await tester.tap(find.text('Update Now'));
      await tester.pumpAndSettle();

      expect(find.text('Open Install Settings'), findsOneWidget);
      await tester.tap(find.text('Open Install Settings'));
      await tester.pumpAndSettle();

      expect(service.openedPermissionSettings, isTrue);
    });
  });
}
