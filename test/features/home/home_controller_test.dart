import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traydrop/core/result.dart';
import 'package:traydrop/features/home/application/home_controller.dart';
import 'package:traydrop/features/home/data/in_memory_home_repository.dart';
import 'package:traydrop/features/home/domain/home_models.dart';
import 'package:traydrop/features/home/domain/home_repository.dart';

class _FailingHomeRepository implements HomeRepository {
  _FailingHomeRepository({
    this.failLoad = false,
    this.failCreate = false,
    this.failToggle = false,
    this.failSetLinkStatus = false,
    HomeRepository? delegate,
  }) : _delegate = delegate ?? InMemoryHomeRepository();

  final bool failLoad;
  final bool failCreate;
  final bool failToggle;
  final bool failSetLinkStatus;
  final HomeRepository _delegate;

  @override
  Future<Result<HomeSnapshot, AppFailure>> loadHome() async {
    if (failLoad) {
      return const Err<HomeSnapshot, AppFailure>(
        UnexpectedFailure('Failed to load home'),
      );
    }
    return _delegate.loadHome();
  }

  @override
  Future<Result<FolderSummary, AppFailure>> createFolder({
    required String name,
    required String colorHex,
  }) async {
    if (failCreate) {
      return const Err<FolderSummary, AppFailure>(
        UnexpectedFailure('Failed to create folder'),
      );
    }
    return _delegate.createFolder(name: name, colorHex: colorHex);
  }

  @override
  Future<Result<FolderSummary, AppFailure>> toggleFolderAutoSync({
    required String folderId,
    required bool enabled,
  }) async {
    if (failToggle) {
      return const Err<FolderSummary, AppFailure>(
        UnexpectedFailure('Failed to toggle auto-sync'),
      );
    }
    return _delegate.toggleFolderAutoSync(
      folderId: folderId,
      enabled: enabled,
    );
  }

  @override
  Future<Result<LaptopLinkStatus, AppFailure>> setLinkStatus(
    LaptopLinkStatus status,
  ) async {
    if (failSetLinkStatus) {
      return const Err<LaptopLinkStatus, AppFailure>(
        UnexpectedFailure('Failed to update link status'),
      );
    }
    return _delegate.setLinkStatus(status);
  }
}

void main() {
  group('HomeController', () {
    test('loads seeded folders with autoSync false and idle status', () async {
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          homeRepositoryProvider.overrideWithValue(InMemoryHomeRepository()),
        ],
      );
      addTearDown(container.dispose);

      final HomeSnapshot snapshot =
          await container.read(homeControllerProvider.future);

      expect(snapshot.linkStatus, LaptopLinkStatus.idle);
      expect(
        snapshot.folders.map((FolderSummary f) => f.name).toList(),
        <String>['DBMS', 'Operating Systems', 'Computer Networks', 'Inbox'],
      );
      for (final FolderSummary folder in snapshot.folders) {
        expect(folder.autoSyncEnabled, isFalse);
      }
    });

    test('createFolder adds a new folder on success', () async {
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          homeRepositoryProvider.overrideWithValue(InMemoryHomeRepository()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(homeControllerProvider.future);
      await container.read(homeControllerProvider.notifier).createFolder(
            name: 'AI',
            colorHex: '#FF6B00',
          );

      final HomeSnapshot? snapshot =
          container.read(homeControllerProvider).valueOrNull;
      expect(snapshot, isNotNull);
      expect(
        snapshot!.folders.any((FolderSummary f) => f.name == 'AI'),
        isTrue,
      );
    });

    test('createFolder handles Err failure without adding folder', () async {
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          homeRepositoryProvider.overrideWithValue(
            _FailingHomeRepository(failCreate: true),
          ),
        ],
      );
      addTearDown(container.dispose);

      final HomeSnapshot initial =
          await container.read(homeControllerProvider.future);
      final int initialCount = initial.folders.length;

      await container.read(homeControllerProvider.notifier).createFolder(
            name: 'AI',
            colorHex: '#FF6B00',
          );

      final HomeSnapshot? current =
          container.read(homeControllerProvider).valueOrNull;
      if (current != null) {
        expect(current.folders.length, initialCount);
        expect(
          current.folders.any((FolderSummary f) => f.name == 'AI'),
          isFalse,
        );
      }
    });

    test('toggleFolderAutoSync updates folder on success', () async {
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          homeRepositoryProvider.overrideWithValue(InMemoryHomeRepository()),
        ],
      );
      addTearDown(container.dispose);

      final HomeSnapshot initial =
          await container.read(homeControllerProvider.future);
      final FolderSummary target = initial.folders.first;

      await container
          .read(homeControllerProvider.notifier)
          .toggleFolderAutoSync(
            folderId: target.id,
            enabled: true,
          );

      final HomeSnapshot? updated =
          container.read(homeControllerProvider).valueOrNull;
      expect(updated, isNotNull);
      final FolderSummary updatedTarget = updated!.folders.firstWhere(
        (FolderSummary f) => f.id == target.id,
      );
      expect(updatedTarget.autoSyncEnabled, isTrue);
    });

    test('toggleFolderAutoSync handles Err without mutating state', () async {
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          homeRepositoryProvider.overrideWithValue(
            _FailingHomeRepository(failToggle: true),
          ),
        ],
      );
      addTearDown(container.dispose);

      final HomeSnapshot initial =
          await container.read(homeControllerProvider.future);
      final FolderSummary target = initial.folders.first;

      await container
          .read(homeControllerProvider.notifier)
          .toggleFolderAutoSync(
            folderId: target.id,
            enabled: true,
          );

      final HomeSnapshot? current =
          container.read(homeControllerProvider).valueOrNull;
      if (current != null) {
        final FolderSummary currentTarget = current.folders.firstWhere(
          (FolderSummary f) => f.id == target.id,
        );
        expect(currentTarget.autoSyncEnabled, isFalse);
      }
    });

    test(
      'setLinkStatus transitions between serving, paused, and idle',
      () async {
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          homeRepositoryProvider.overrideWithValue(InMemoryHomeRepository()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(homeControllerProvider.future);
      final HomeController controller =
          container.read(homeControllerProvider.notifier);

      await controller.setLinkStatus(LaptopLinkStatus.servingOnLan);
      expect(
        container.read(homeControllerProvider).valueOrNull?.linkStatus,
        LaptopLinkStatus.servingOnLan,
      );

      await controller.setLinkStatus(LaptopLinkStatus.paused);
      expect(
        container.read(homeControllerProvider).valueOrNull?.linkStatus,
        LaptopLinkStatus.paused,
      );

      await controller.setLinkStatus(LaptopLinkStatus.idle);
      expect(
        container.read(homeControllerProvider).valueOrNull?.linkStatus,
        LaptopLinkStatus.idle,
      );
    });

    test('setLinkStatus handles Err without mutating linkStatus', () async {
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          homeRepositoryProvider.overrideWithValue(
            _FailingHomeRepository(failSetLinkStatus: true),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(homeControllerProvider.future);
      await container
          .read(homeControllerProvider.notifier)
          .setLinkStatus(LaptopLinkStatus.servingOnLan);

      expect(
        container.read(homeControllerProvider).valueOrNull?.linkStatus,
        LaptopLinkStatus.idle,
      );
    });

    test('filteredFoldersProvider filters by search query', () async {
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          homeRepositoryProvider.overrideWithValue(InMemoryHomeRepository()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(homeControllerProvider.future);

      container.read(homeSearchQueryProvider.notifier).state = 'DBMS';
      final List<FolderSummary> filtered =
          container.read(filteredFoldersProvider);
      expect(filtered.length, 1);
      expect(filtered.first.name, 'DBMS');

      container.read(homeSearchQueryProvider.notifier).state = '';
      final List<FolderSummary> restored =
          container.read(filteredFoldersProvider);
      expect(restored.length, 4);
    });

    test('initial loadHome returning Err yields AsyncError', () async {
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          homeRepositoryProvider.overrideWithValue(
            _FailingHomeRepository(failLoad: true),
          ),
        ],
      );
      addTearDown(container.dispose);

      await expectLater(
        container.read(homeControllerProvider.future),
        throwsA(isA<StateError>()),
      );
      expect(container.read(homeControllerProvider).hasError, isTrue);
    });
  });
}
