import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:traydrop/features/home/application/home_controller.dart';
import 'package:traydrop/features/home/domain/home_models.dart';
import 'package:traydrop/features/home/presentation/widgets/create_folder_sheet.dart';
import 'package:traydrop/features/home/presentation/widgets/folder_card.dart';
import 'package:traydrop/features/home/presentation/widgets/laptop_link_pill.dart';
import 'package:traydrop/features/home/presentation/widgets/recent_files_strip.dart';
import 'package:traydrop/theme/app_theme.dart';

/// Primary home screen showing link status, search, recent files, and folders.
class HomeShellScreen extends ConsumerStatefulWidget {
  const HomeShellScreen({super.key});

  @override
  ConsumerState<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends ConsumerState<HomeShellScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreateFolderSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) => const CreateFolderSheet(),
    );
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(homeSearchQueryProvider.notifier).state = '';
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<HomeSnapshot> homeState =
        ref.watch(homeControllerProvider);
    final List<FolderSummary> filteredFolders =
        ref.watch(filteredFoldersProvider);
    final String searchQuery = ref.watch(homeSearchQueryProvider);
    final AppSpacingTokens spacing = AppSpacingTokens.of(context);
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: spacing.md,
        title: Row(
          children: <Widget>[
            Image.asset(
              'assets/icon/traydrop_logo.png',
              width: 28,
              height: 28,
            ),
            SizedBox(width: spacing.sm),
            const Text('TrayDrop'),
          ],
        ),
        actions: <Widget>[
          homeState.when(
            data: (HomeSnapshot snapshot) => Padding(
              padding: EdgeInsets.only(right: spacing.md),
              child: LaptopLinkPill(status: snapshot.linkStatus),
            ),
            loading: () => const SizedBox.shrink(),
            error: (Object error, StackTrace stackTrace) =>
                const SizedBox.shrink(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await _openCreateFolderSheet();
        },
        icon: const Icon(Icons.create_new_folder_outlined),
        label: const Text('New folder'),
      ),
      body: homeState.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (Object error, StackTrace stackTrace) => Center(
          child: Padding(
            padding: EdgeInsets.all(spacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                SizedBox(height: spacing.md),
                FilledButton(
                  onPressed: () async {
                    await ref.read(homeControllerProvider.notifier).refresh();
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (HomeSnapshot snapshot) => RefreshIndicator(
          onRefresh: () async {
            await ref.read(homeControllerProvider.notifier).refresh();
          },
          child: CustomScrollView(
            slivers: <Widget>[
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  spacing.md,
                  spacing.sm,
                  spacing.md,
                  spacing.md,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate(<Widget>[
                    TextField(
                      controller: _searchController,
                      onChanged: (String value) {
                        ref.read(homeSearchQueryProvider.notifier).state =
                            value;
                      },
                      decoration: InputDecoration(
                        hintText: 'Search folders',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: searchQuery.isNotEmpty
                            ? IconButton(
                                onPressed: _clearSearch,
                                icon: const Icon(Icons.close),
                                tooltip: 'Clear search',
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    SizedBox(height: spacing.lg),
                    Text(
                      'Recent files',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: spacing.sm),
                    RecentFilesStrip(files: snapshot.recentFiles),
                    SizedBox(height: spacing.lg),
                    Text(
                      'Folders',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ]),
                ),
              ),
              if (snapshot.folders.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(spacing.lg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            'No folders yet',
                            style: theme.textTheme.titleMedium,
                          ),
                          SizedBox(height: spacing.sm),
                          FilledButton(
                            onPressed: () async {
                              await _openCreateFolderSheet();
                            },
                            child: const Text('Create folder'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (filteredFolders.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(spacing.lg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            'No folders match "$searchQuery"',
                            style: theme.textTheme.titleMedium,
                          ),
                          SizedBox(height: spacing.sm),
                          OutlinedButton(
                            onPressed: _clearSearch,
                            child: const Text('Clear search'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    spacing.md,
                    0,
                    spacing.md,
                    spacing.xl * 2,
                  ),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: spacing.sm + 2,
                      mainAxisSpacing: spacing.sm + 2,
                      childAspectRatio: 1.05,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (BuildContext context, int index) {
                        final FolderSummary folder = filteredFolders[index];
                        return FolderCard(
                          folder: folder,
                          onToggleAutoSync: (bool enabled) async {
                            await ref
                                .read(homeControllerProvider.notifier)
                                .toggleFolderAutoSync(
                                  folderId: folder.id,
                                  enabled: enabled,
                                );
                          },
                        );
                      },
                      childCount: filteredFolders.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
