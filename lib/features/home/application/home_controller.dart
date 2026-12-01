import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:traydrop/core/result.dart';
import 'package:traydrop/features/home/data/in_memory_home_repository.dart';
import 'package:traydrop/features/home/domain/home_models.dart';
import 'package:traydrop/features/home/domain/home_repository.dart';

final homeRepositoryProvider = Provider<HomeRepository>(
  (Ref ref) => InMemoryHomeRepository(),
);

class HomeController extends AutoDisposeAsyncNotifier<HomeSnapshot> {
  @override
  Future<HomeSnapshot> build() async {
    return _loadSnapshot();
  }

  Future<void> refresh() async {
    state = const AsyncLoading<HomeSnapshot>();
    state = await AsyncValue.guard(_loadSnapshot);
  }

  Future<Result<FolderSummary, AppFailure>> createFolder({
    required String name,
    required String colorHex,
  }) async {
    final HomeRepository repository = ref.read(homeRepositoryProvider);
    final Result<FolderSummary, AppFailure> result =
        await repository.createFolder(name: name, colorHex: colorHex);
    if (result is Ok<FolderSummary, AppFailure>) {
      final HomeSnapshot? current = state.valueOrNull;
      if (current != null) {
        state = AsyncData<HomeSnapshot>(
          current.copyWith(
            folders: List<FolderSummary>.unmodifiable(
              <FolderSummary>[...current.folders, result.value],
            ),
          ),
        );
      } else {
        state = AsyncData<HomeSnapshot>(await _loadSnapshot());
      }
    }
    return result;
  }

  Future<Result<FolderSummary, AppFailure>> toggleFolderAutoSync({
    required String folderId,
    required bool enabled,
  }) async {
    final HomeRepository repository = ref.read(homeRepositoryProvider);
    final Result<FolderSummary, AppFailure> result = await repository
        .toggleFolderAutoSync(folderId: folderId, enabled: enabled);
    if (result is Ok<FolderSummary, AppFailure>) {
      final HomeSnapshot? current = state.valueOrNull;
      if (current != null) {
        final FolderSummary updated = result.value;
        state = AsyncData<HomeSnapshot>(
          current.copyWith(
            folders: List<FolderSummary>.unmodifiable(
              current.folders.map(
                (FolderSummary folder) =>
                    folder.id == updated.id ? updated : folder,
              ),
            ),
          ),
        );
      } else {
        state = AsyncData<HomeSnapshot>(await _loadSnapshot());
      }
    }
    return result;
  }

  Future<Result<LaptopLinkStatus, AppFailure>> setLinkStatus(
    LaptopLinkStatus status,
  ) async {
    final HomeRepository repository = ref.read(homeRepositoryProvider);
    final Result<LaptopLinkStatus, AppFailure> result =
        await repository.setLinkStatus(status);
    if (result is Ok<LaptopLinkStatus, AppFailure>) {
      final HomeSnapshot? current = state.valueOrNull;
      if (current != null) {
        state = AsyncData<HomeSnapshot>(
          current.copyWith(linkStatus: result.value),
        );
      } else {
        state = AsyncData<HomeSnapshot>(await _loadSnapshot());
      }
    }
    return result;
  }

  Future<HomeSnapshot> _loadSnapshot() async {
    final HomeRepository repository = ref.read(homeRepositoryProvider);
    final Result<HomeSnapshot, AppFailure> result = await repository.loadHome();
    return switch (result) {
      Ok<HomeSnapshot, AppFailure>(:final value) => value,
      Err<HomeSnapshot, AppFailure>(:final failure) =>
        throw StateError(failure.message),
    };
  }
}

AutoDisposeAsyncNotifierProvider<HomeController, HomeSnapshot>
    _createHomeControllerProvider() {
  return AutoDisposeAsyncNotifierProvider<HomeController, HomeSnapshot>(
    HomeController.new,
  );
}

final AutoDisposeAsyncNotifierProvider<HomeController, HomeSnapshot>
    homeControllerProvider = _createHomeControllerProvider();

final homeSearchQueryProvider = StateProvider<String>((Ref ref) => '');

final filteredFoldersProvider = Provider<List<FolderSummary>>((Ref ref) {
  final AsyncValue<HomeSnapshot> homeState = ref.watch(homeControllerProvider);
  final String query = ref.watch(homeSearchQueryProvider).trim().toLowerCase();

  return homeState.maybeWhen(
    data: (HomeSnapshot snapshot) {
      if (query.isEmpty) {
        return snapshot.folders;
      }
      return snapshot.folders
          .where((FolderSummary f) => f.name.toLowerCase().contains(query))
          .toList(growable: false);
    },
    orElse: () => const <FolderSummary>[],
  );
});
