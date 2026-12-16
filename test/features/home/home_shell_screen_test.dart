import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traydrop/core/result.dart';
import 'package:traydrop/features/diagnostics/presentation/spike_tester_screen.dart';
import 'package:traydrop/features/home/application/home_controller.dart';
import 'package:traydrop/features/home/data/in_memory_home_repository.dart';
import 'package:traydrop/features/home/domain/home_models.dart';
import 'package:traydrop/features/home/domain/home_repository.dart';
import 'package:traydrop/features/home/presentation/home_shell_screen.dart';
import 'package:traydrop/features/home/presentation/widgets/create_folder_sheet.dart';
import 'package:traydrop/features/home/presentation/widgets/folder_card.dart';
import 'package:traydrop/features/home/presentation/widgets/laptop_link_pill.dart';
import 'package:traydrop/features/home/presentation/widgets/recent_files_strip.dart';
import 'package:traydrop/features/updates/application/update_controller.dart';
import 'package:traydrop/features/updates/data/update_service.dart';
import 'package:traydrop/features/updates/domain/release_info.dart';
import 'package:traydrop/theme/app_theme.dart';

class _StubHomeRepository implements HomeRepository {
  _StubHomeRepository({
    required this.onLoad,
    HomeRepository? delegate,
  }) : _delegate = delegate ?? InMemoryHomeRepository();

  final Future<Result<HomeSnapshot, AppFailure>> Function() onLoad;
  final HomeRepository _delegate;

  @override
  Future<Result<HomeSnapshot, AppFailure>> loadHome() {
    return onLoad();
  }

  @override
  Future<Result<FolderSummary, AppFailure>> createFolder({
    required String name,
    required String colorHex,
  }) {
    return _delegate.createFolder(name: name, colorHex: colorHex);
  }

  @override
  Future<Result<FolderSummary, AppFailure>> toggleFolderAutoSync({
    required String folderId,
    required bool enabled,
  }) {
    return _delegate.toggleFolderAutoSync(
      folderId: folderId,
      enabled: enabled,
    );
  }

  @override
  Future<Result<LaptopLinkStatus, AppFailure>> setLinkStatus(
    LaptopLinkStatus status,
  ) {
    return _delegate.setLinkStatus(status);
  }
}

class _NoopUpdateService implements UpdateService {
  String? _skippedTag;
  DateTime? _snoozedUntil;

  @override
  Future<AppVersionInfo> getAppInfo() async => const AppVersionInfo(
        versionName: '0.1.5',
        versionCode: 5,
        cacheDirPath: '/tmp/traydrop_test',
        isSelfInstaller: false,
      );

  @override
  Future<ReleaseInfo?> checkForUpdate({
    required String currentVersion,
  }) async =>
      null;

  @override
  Future<String> downloadApk(
    ReleaseInfo release, {
    required void Function(double progress) onProgress,
  }) async =>
      '/tmp/traydrop_test/update.apk';

  @override
  Future<bool> canRequestPackageInstalls() async => true;

  @override
  Future<void> openInstallPermissionSettings() async {}

  @override
  Future<void> installApk(String apkPath) async {}

  @override
  Future<void> openReleaseUrl(String url) async {}

  @override
  Future<DateTime?> getSnoozedUntil() async => _snoozedUntil;

  @override
  Future<void> setSnoozedUntil(DateTime? until) async {
    _snoozedUntil = until;
  }

  @override
  Future<String?> getSkippedTag() async => _skippedTag;

  @override
  Future<void> setSkippedTag(String? tag) async {
    _skippedTag = tag;
  }
}

Widget _buildTestApp({
  required HomeRepository repository,
  UpdateService? updateService,
}) {
  return ProviderScope(
    key: ValueKey<HomeRepository>(repository),
    overrides: <Override>[
      homeRepositoryProvider.overrideWithValue(repository),
      updateServiceProvider.overrideWithValue(
        updateService ?? _NoopUpdateService(),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const HomeShellScreen(),
    ),
  );
}

void _setMobileViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(480, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('HomeShellScreen', () {
    testWidgets('renders editorial layout with 4 folders and recent drops', (
      WidgetTester tester,
    ) async {
      _setMobileViewport(tester);
      await tester.pumpWidget(
        _buildTestApp(repository: InMemoryHomeRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.text('TrayDrop'), findsOneWidget);
      expect(find.byType(LaptopLinkPill), findsOneWidget);
      expect(find.text('Linux Laptop · Ready'), findsOneWidget);
      expect(find.text('Local session idle'), findsOneWidget);
      expect(find.text('Serve'), findsOneWidget);
      expect(find.text('SUBJECTS'), findsOneWidget);
      expect(find.byType(FolderCard), findsNWidgets(4));
      expect(find.text('RECENT DROPS'), findsOneWidget);
      expect(find.byType(RecentFilesStrip), findsOneWidget);
      expect(find.text('DBMS_Unit3_2026-12-01.pdf'), findsOneWidget);
      expect(find.text('Library'), findsOneWidget);
      expect(find.text('Devices'), findsOneWidget);
      expect(find.text('Rules'), findsOneWidget);
    });

    testWidgets('tapping Serve and Pause transitions link status', (
      WidgetTester tester,
    ) async {
      _setMobileViewport(tester);
      await tester.pumpWidget(
        _buildTestApp(repository: InMemoryHomeRepository()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Serve'));
      await tester.pumpAndSettle();

      expect(find.text('Serving on LAN'), findsWidgets);
      expect(find.text('Pause'), findsOneWidget);

      await tester.tap(find.text('Pause'));
      await tester.pumpAndSettle();

      expect(find.text('Session paused'), findsWidgets);
      expect(find.text('Resume'), findsOneWidget);
    });

    testWidgets('filters folders by search toggle and restores on clear', (
      WidgetTester tester,
    ) async {
      _setMobileViewport(tester);
      await tester.pumpWidget(
        _buildTestApp(repository: InMemoryHomeRepository()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Search subjects'));
      await tester.pumpAndSettle();

      final Finder searchField = find.byType(TextField).first;
      await tester.enterText(searchField, 'DBMS');
      await tester.pumpAndSettle();

      expect(find.byType(FolderCard), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(FolderCard),
          matching: find.text('DBMS'),
        ),
        findsOneWidget,
      );

      await tester.enterText(searchField, '');
      await tester.pumpAndSettle();

      expect(find.byType(FolderCard), findsNWidgets(4));
    });

    testWidgets('creates a folder via + New and CreateFolderSheet', (
      WidgetTester tester,
    ) async {
      _setMobileViewport(tester);
      await tester.pumpWidget(
        _buildTestApp(repository: InMemoryHomeRepository()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('+ New'));
      await tester.pumpAndSettle();

      expect(find.byType(CreateFolderSheet), findsOneWidget);

      final Finder sheetInput = find.descendant(
        of: find.byType(CreateFolderSheet),
        matching: find.byType(TextField),
      );
      await tester.enterText(sheetInput, 'AI');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Create folder'));
      await tester.pumpAndSettle();

      expect(find.byType(CreateFolderSheet), findsNothing);
      expect(find.text('AI'), findsOneWidget);
      expect(find.byType(FolderCard), findsNWidgets(5));
    });

    testWidgets('tapping FolderCard enables Auto-sync via sheet', (
      WidgetTester tester,
    ) async {
      _setMobileViewport(tester);
      await tester.pumpWidget(
        _buildTestApp(repository: InMemoryHomeRepository()),
      );
      await tester.pumpAndSettle();

      final Finder dbmsCard = find.ancestor(
        of: find.text('DBMS'),
        matching: find.byType(FolderCard),
      );
      await tester.ensureVisible(dbmsCard);
      await tester.tap(dbmsCard);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Enable Auto-sync'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: dbmsCard,
          matching: find.textContaining('Auto-sync'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('switches bottom nav tabs to Devices and Rules', (
      WidgetTester tester,
    ) async {
      _setMobileViewport(tester);
      await tester.pumpWidget(
        _buildTestApp(repository: InMemoryHomeRepository()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Devices'));
      await tester.pumpAndSettle();
      expect(find.byType(FolderCard), findsNothing);

      await tester.tap(find.text('Rules'));
      await tester.pumpAndSettle();
      expect(find.byType(FolderCard), findsNothing);

      await tester.tap(find.text('Library'));
      await tester.pumpAndSettle();
      expect(find.byType(FolderCard), findsNWidgets(4));
    });

    testWidgets('shows LinearProgressIndicator while Completer is pending', (
      WidgetTester tester,
    ) async {
      _setMobileViewport(tester);
      final Completer<Result<HomeSnapshot, AppFailure>> completer =
          Completer<Result<HomeSnapshot, AppFailure>>();

      await tester.pumpWidget(
        _buildTestApp(
          repository: _StubHomeRepository(onLoad: () => completer.future),
        ),
      );
      await tester.pump();

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      final Result<HomeSnapshot, AppFailure> loaded =
          await InMemoryHomeRepository().loadHome();
      completer.complete(loaded);
      await tester.pumpAndSettle();

      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(FolderCard), findsNWidgets(4));
    });

    testWidgets('shows error state and recovers on Retry', (
      WidgetTester tester,
    ) async {
      _setMobileViewport(tester);
      int attempts = 0;
      await tester.pumpWidget(
        _buildTestApp(
          repository: _StubHomeRepository(
            onLoad: () async {
              attempts += 1;
              if (attempts == 1) {
                return const Err<HomeSnapshot, AppFailure>(
                  UnexpectedFailure('Network error'),
                );
              }
              return InMemoryHomeRepository().loadHome();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(FolderCard), findsNWidgets(4));
    });

    testWidgets('shows empty folders state when no folders exist', (
      WidgetTester tester,
    ) async {
      _setMobileViewport(tester);
      const HomeSnapshot emptySnapshot = HomeSnapshot(
        linkStatus: LaptopLinkStatus.idle,
        folders: <FolderSummary>[],
        recentFiles: <RecentFileItem>[],
      );

      await tester.pumpWidget(
        _buildTestApp(
          repository: _StubHomeRepository(
            onLoad: () async =>
                const Ok<HomeSnapshot, AppFailure>(emptySnapshot),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FolderCard), findsNothing);
    });

    testWidgets(
        'renders 2-line folder titles without overflow on narrow viewport', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestApp(repository: InMemoryHomeRepository()),
      );
      await tester.pumpAndSettle();

      final Text osText = tester.widget<Text>(find.text('Operating Systems'));
      final Text cnText = tester.widget<Text>(find.text('Computer Networks'));
      expect(osText.maxLines, 2);
      expect(cnText.maxLines, 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('navigates to SpikeTesterScreen from Devices tab', (
      WidgetTester tester,
    ) async {
      _setMobileViewport(tester);
      await tester.pumpWidget(
        _buildTestApp(repository: InMemoryHomeRepository()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Devices'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Spike Tester'));
      await tester.pumpAndSettle();

      expect(find.byType(SpikeTesterScreen), findsOneWidget);
    });

    testWidgets(
        'Devices tab renders App Updates card and checks for updates', (
      WidgetTester tester,
    ) async {
      _setMobileViewport(tester);
      await tester.pumpWidget(
        _buildTestApp(repository: InMemoryHomeRepository()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Devices'));
      await tester.pumpAndSettle();

      expect(find.text('App Updates'), findsOneWidget);
      expect(find.text('Check for Updates'), findsOneWidget);

      await tester.tap(find.text('Check for Updates'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('You are on the latest version'),
        findsOneWidget,
      );
    });
  });
}
