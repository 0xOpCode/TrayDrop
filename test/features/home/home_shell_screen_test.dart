import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traydrop/core/result.dart';
import 'package:traydrop/features/home/application/home_controller.dart';
import 'package:traydrop/features/home/data/in_memory_home_repository.dart';
import 'package:traydrop/features/home/domain/home_models.dart';
import 'package:traydrop/features/home/domain/home_repository.dart';
import 'package:traydrop/features/home/presentation/home_shell_screen.dart';
import 'package:traydrop/features/home/presentation/widgets/create_folder_sheet.dart';
import 'package:traydrop/features/home/presentation/widgets/folder_card.dart';
import 'package:traydrop/features/home/presentation/widgets/laptop_link_pill.dart';
import 'package:traydrop/features/home/presentation/widgets/recent_files_strip.dart';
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
}

Widget _buildTestApp({required HomeRepository repository}) {
  return ProviderScope(
    key: ValueKey<HomeRepository>(repository),
    overrides: <Override>[
      homeRepositoryProvider.overrideWithValue(repository),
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
    testWidgets('renders TrayDrop, link pill, recent strip, and 5 cards', (
      WidgetTester tester,
    ) async {
      _setMobileViewport(tester);
      await tester.pumpWidget(
        _buildTestApp(repository: InMemoryHomeRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.text('TrayDrop'), findsOneWidget);
      expect(find.byType(LaptopLinkPill), findsOneWidget);
      expect(find.text('Idle'), findsOneWidget);
      expect(find.byType(RecentFilesStrip), findsOneWidget);
      expect(find.byType(FolderCard), findsNWidgets(5));
      expect(find.text('Auto-Sync: OFF'), findsNWidgets(5));
    });

    testWidgets('renders Serving on LAN and Paused link statuses', (
      WidgetTester tester,
    ) async {
      const HomeSnapshot servingSnapshot = HomeSnapshot(
        linkStatus: LaptopLinkStatus.servingOnLan,
        folders: <FolderSummary>[],
        recentFiles: <RecentFileItem>[],
      );

      await tester.pumpWidget(
        _buildTestApp(
          repository: _StubHomeRepository(
            onLoad: () async =>
                const Ok<HomeSnapshot, AppFailure>(servingSnapshot),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Serving on LAN'), findsOneWidget);

      const HomeSnapshot pausedSnapshot = HomeSnapshot(
        linkStatus: LaptopLinkStatus.paused,
        folders: <FolderSummary>[],
        recentFiles: <RecentFileItem>[],
      );

      await tester.pumpWidget(
        _buildTestApp(
          repository: _StubHomeRepository(
            onLoad: () async =>
                const Ok<HomeSnapshot, AppFailure>(pausedSnapshot),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Paused'), findsOneWidget);
    });

    testWidgets('filters folders by search query and restores on clear', (
      WidgetTester tester,
    ) async {
      _setMobileViewport(tester);
      await tester.pumpWidget(
        _buildTestApp(repository: InMemoryHomeRepository()),
      );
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

      expect(find.byType(FolderCard), findsNWidgets(5));
    });

    testWidgets('creates a folder via FAB and CreateFolderSheet', (
      WidgetTester tester,
    ) async {
      _setMobileViewport(tester);
      await tester.pumpWidget(
        _buildTestApp(repository: InMemoryHomeRepository()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expect(find.byType(CreateFolderSheet), findsOneWidget);

      final Finder sheetInput = find.descendant(
        of: find.byType(CreateFolderSheet),
        matching: find.byType(TextField),
      );
      await tester.enterText(sheetInput, 'AI');
      await tester.pumpAndSettle();

      final Finder submitButton = find.descendant(
        of: find.byType(CreateFolderSheet),
        matching: find.byType(FilledButton),
      );
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(find.byType(CreateFolderSheet), findsNothing);
      expect(find.text('AI'), findsOneWidget);
      expect(find.byType(FolderCard), findsNWidgets(6));
    });

    testWidgets('toggles auto-sync via badge tap and confirmation sheet', (
      WidgetTester tester,
    ) async {
      _setMobileViewport(tester);
      await tester.pumpWidget(
        _buildTestApp(repository: InMemoryHomeRepository()),
      );
      await tester.pumpAndSettle();

      final Finder offBadge = find.text('Auto-Sync: OFF').first;
      await tester.ensureVisible(offBadge);
      await tester.tap(offBadge);
      await tester.pumpAndSettle();

      final Finder confirmButton = find.byType(FilledButton).last;
      await tester.tap(confirmButton);
      await tester.pumpAndSettle();

      expect(find.text('Auto-Sync: ON'), findsOneWidget);
    });

    testWidgets('shows loading state while Completer is pending', (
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

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      final Result<HomeSnapshot, AppFailure> loaded =
          await InMemoryHomeRepository().loadHome();
      completer.complete(loaded);
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(FolderCard), findsNWidgets(5));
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

      expect(find.byType(FolderCard), findsNWidgets(5));
    });

    testWidgets('shows empty folders state when no folders exist', (
      WidgetTester tester,
    ) async {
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
  });
}
