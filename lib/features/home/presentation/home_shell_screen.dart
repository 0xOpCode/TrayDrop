import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:traydrop/features/diagnostics/presentation/spike_tester_screen.dart';
import 'package:traydrop/features/home/domain/home_models.dart';
import 'package:traydrop/features/home/application/home_controller.dart';
import 'package:traydrop/features/home/presentation/widgets/create_folder_sheet.dart';
import 'package:traydrop/features/home/presentation/widgets/editorial_artwork.dart';
import 'package:traydrop/features/home/presentation/widgets/folder_card.dart';
import 'package:traydrop/features/home/presentation/widgets/laptop_link_pill.dart';
import 'package:traydrop/features/home/presentation/widgets/recent_files_strip.dart';
import 'package:traydrop/features/updates/application/update_controller.dart';
import 'package:traydrop/features/updates/presentation/update_prompt_sheet.dart';
import 'package:traydrop/theme/app_theme.dart';

class HomeShellScreen extends ConsumerStatefulWidget {
  const HomeShellScreen({super.key});

  @override
  ConsumerState<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends ConsumerState<HomeShellScreen> {
  int _tabIndex = 0;
  bool _searchVisible = false;
  bool _showingUpdateSheet = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(updateControllerProvider.notifier).checkOnStartup());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color surface =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final Color ink = isDark ? AppColors.darkInk : AppColors.lightInk;
    final Color mutedInk =
        isDark ? AppColors.darkMutedInk : AppColors.lightMutedInk;
    final Color accent = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final Color outline =
        isDark ? AppColors.darkOutline : AppColors.lightOutline;

    final AsyncValue<HomeSnapshot> homeAsync =
        ref.watch(homeControllerProvider);

    ref.listen<UpdateState>(
      updateControllerProvider,
      (UpdateState? previous, UpdateState next) {
        if (next.shouldPrompt &&
            next.availableRelease != null &&
            !(previous?.shouldPrompt ?? false) &&
            !_showingUpdateSheet) {
          _showingUpdateSheet = true;
          unawaited(
            UpdatePromptSheet.show(
              context,
              release: next.availableRelease!,
            ).whenComplete(() {
              if (!mounted) return;
              _showingUpdateSheet = false;
              if (ref.read(updateControllerProvider).shouldPrompt) {
                ref.read(updateControllerProvider.notifier).dismissPrompt();
              }
            }),
          );
        }
      },
    );

    return Scaffold(
      backgroundColor: surface,
      body: SafeArea(
        child: homeAsync.when(
          loading: () => _buildLoading(isDark, accent, outline),
          error: (Object error, StackTrace stackTrace) => _buildError(
            isDark: isDark,
            ink: ink,
            mutedInk: mutedInk,
            outline: outline,
            message: error.toString(),
          ),
          data: (HomeSnapshot snapshot) {
            return switch (_tabIndex) {
              0 => _buildLibraryTab(
                  context: context,
                  snapshot: snapshot,
                  isDark: isDark,
                  ink: ink,
                  mutedInk: mutedInk,
                  accent: accent,
                  outline: outline,
                ),
              1 => _buildDevicesTab(
                  snapshot: snapshot,
                  isDark: isDark,
                  ink: ink,
                  mutedInk: mutedInk,
                  accent: accent,
                  outline: outline,
                ),
              _ => _buildRulesTab(
                  snapshot: snapshot,
                  isDark: isDark,
                  ink: ink,
                  mutedInk: mutedInk,
                  accent: accent,
                  outline: outline,
                ),
            };
          },
        ),
      ),
      bottomNavigationBar: _EditorialBottomNav(
        currentIndex: _tabIndex,
        onTap: (int index) => setState(() => _tabIndex = index),
      ),
    );
  }

  Widget _buildLoading(bool isDark, Color accent, Color outline) {
    final Color boxColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    return Column(
      children: <Widget>[
        LinearProgressIndicator(
          minHeight: 2,
          color: accent,
          backgroundColor: outline,
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  height: 36,
                  width: 140,
                  decoration: BoxDecoration(
                    color: boxColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  height: 108,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: boxColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: outline),
                  ),
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.15,
                    children: List<Widget>.generate(
                      4,
                      (_) => Container(
                        decoration: BoxDecoration(
                          color: boxColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: outline),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildError({
    required bool isDark,
    required Color ink,
    required Color mutedInk,
    required Color outline,
    required String message,
  }) {
    final Color errorColor =
        isDark ? AppColors.statusErrorDark : AppColors.statusError;
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: errorColor.withValues(alpha: 0.5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Unable to load TrayDrop',
                style: AppTypography.cardTitle(ink),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 13,
                  color: mutedInk,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: errorColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  unawaited(
                    ref.read(homeControllerProvider.notifier).refresh(),
                  );
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLibraryTab({
    required BuildContext context,
    required HomeSnapshot snapshot,
    required bool isDark,
    required Color ink,
    required Color mutedInk,
    required Color accent,
    required Color outline,
  }) {
    final String query =
        ref.watch(homeSearchQueryProvider).trim().toLowerCase();
    final List<FolderSummary> folders = query.isEmpty
        ? snapshot.folders
        : snapshot.folders
            .where((FolderSummary f) => f.name.toLowerCase().contains(query))
            .toList();

    return CustomScrollView(
      slivers: <Widget>[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        'TrayDrop',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.displayTitle(ink),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: LaptopLinkPill(status: snapshot.linkStatus),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _HeroSessionCard(
                  status: snapshot.linkStatus,
                  isDark: isDark,
                  ink: ink,
                  mutedInk: mutedInk,
                  accent: accent,
                  outline: outline,
                  onAction: () {
                    final LaptopLinkStatus next = switch (snapshot.linkStatus) {
                      LaptopLinkStatus.idle => LaptopLinkStatus.servingOnLan,
                      LaptopLinkStatus.servingOnLan => LaptopLinkStatus.paused,
                      LaptopLinkStatus.paused => LaptopLinkStatus.servingOnLan,
                    };
                    unawaited(
                      ref
                          .read(homeControllerProvider.notifier)
                          .setLinkStatus(next),
                    );
                  },
                ),
                const SizedBox(height: 28),
                Row(
                  children: <Widget>[
                    Text(
                      'SUBJECTS',
                      style: AppTypography.monoEyebrow(mutedInk),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: Icon(
                        Icons.network_check,
                        size: 20,
                        color: mutedInk,
                      ),
                      tooltip: 'Spike Tester',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      onPressed: () {
                        unawaited(
                          Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => const SpikeTesterScreen(),
                            ),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: Icon(Icons.search, size: 20, color: mutedInk),
                      tooltip: 'Search subjects',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      onPressed: () {
                        setState(() {
                          _searchVisible = !_searchVisible;
                          if (!_searchVisible) {
                            _searchController.clear();
                            ref.read(homeSearchQueryProvider.notifier).state =
                                '';
                          }
                        });
                      },
                    ),
                    TextButton(
                      onPressed: () async {
                        await _openCreateFolderSheet(context);
                      },
                      child: Text(
                        '+ New',
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontWeight: FontWeight.w600,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_searchVisible || query.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _searchController,
                    onChanged: (String value) {
                      ref.read(homeSearchQueryProvider.notifier).state = value;
                    },
                    decoration: InputDecoration(
                      hintText: 'Filter subjects',
                      isDense: true,
                      suffixIcon: query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                ref
                                    .read(homeSearchQueryProvider.notifier)
                                    .state = '';
                              },
                            )
                          : null,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: outline),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: accent, width: 1.5),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
        if (folders.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: outline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      query.isEmpty
                          ? 'No subjects yet'
                          : 'No matching subjects',
                      style: AppTypography.cardTitle(ink),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () async {
                        if (query.isEmpty) {
                          await _openCreateFolderSheet(context);
                        } else {
                          _searchController.clear();
                          ref.read(homeSearchQueryProvider.notifier).state = '';
                        }
                      },
                      child: Text(
                        query.isEmpty ? 'Create folder' : 'Clear search',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.04,
              ),
              delegate: SliverChildBuilderDelegate(
                (BuildContext context, int index) {
                  final FolderSummary folder = folders[index];
                  return FolderCard(
                    folder: folder,
                    onToggleAutoSync: () {
                      unawaited(
                        ref
                            .read(homeControllerProvider.notifier)
                            .toggleFolderAutoSync(
                              folderId: folder.id,
                              enabled: !folder.autoSyncEnabled,
                            ),
                      );
                    },
                  );
                },
                childCount: folders.length,
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'RECENT DROPS',
                  style: AppTypography.monoEyebrow(mutedInk),
                ),
                const SizedBox(height: 12),
                RecentFilesStrip(files: snapshot.recentFiles),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDevicesTab({
    required HomeSnapshot snapshot,
    required bool isDark,
    required Color ink,
    required Color mutedInk,
    required Color accent,
    required Color outline,
  }) {
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final bool isServing = snapshot.linkStatus == LaptopLinkStatus.servingOnLan;
    final UpdateState updateState = ref.watch(updateControllerProvider);
    final String updateSubtitle = updateState.statusMessage ??
        'Checks GitHub Releases automatically for new builds.';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Devices', style: AppTypography.displayTitle(ink)),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        'Linux Laptop',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.cardTitle(ink),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: LaptopLinkPill(status: snapshot.linkStatus),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  isServing
                      ? 'Actively serving auto-sync folders over local Wi-Fi.'
                      : 'Ready to serve auto-sync folders when you start '
                          'the LAN session.',
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 13,
                    color: mutedInk,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor:
                        isDark ? AppColors.darkSurface : AppColors.lightSurface,
                  ),
                  onPressed: () {
                    final LaptopLinkStatus next = isServing
                        ? LaptopLinkStatus.paused
                        : LaptopLinkStatus.servingOnLan;
                    unawaited(
                      ref
                          .read(homeControllerProvider.notifier)
                          .setLinkStatus(next),
                    );
                  },
                  child: Text(isServing ? 'Pause' : 'Serve'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Network & Share Spike Tester',
                  style: AppTypography.cardTitle(ink),
                ),
                const SizedBox(height: 8),
                Text(
                  'Inspect LAN discovery, HTTP serving, and Android share '
                  'intent diagnostics.',
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 13,
                    color: mutedInk,
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ink,
                    side: BorderSide(color: outline),
                  ),
                  onPressed: () {
                    unawaited(
                      Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => const SpikeTesterScreen(),
                        ),
                      ),
                    );
                  },
                  child: const Text('Open Spike Tester'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'App Updates',
                  style: AppTypography.cardTitle(ink),
                ),
                const SizedBox(height: 8),
                Text(
                  'Installed v${updateState.currentVersion} · $updateSubtitle',
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 13,
                    color: mutedInk,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: <Widget>[
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ink,
                        side: BorderSide(color: outline),
                      ),
                      onPressed: updateState.isChecking
                          ? null
                          : () {
                              unawaited(
                                ref
                                    .read(updateControllerProvider.notifier)
                                    .checkManually(),
                              );
                            },
                      child: const Text('Check for Updates'),
                    ),
                    if (updateState.availableRelease != null)
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: isDark
                              ? AppColors.darkSurface
                              : AppColors.lightSurface,
                        ),
                        onPressed: () {
                          _showingUpdateSheet = true;
                          unawaited(
                            UpdatePromptSheet.show(
                              context,
                              release: updateState.availableRelease!,
                            ).whenComplete(() {
                              if (!mounted) return;
                              _showingUpdateSheet = false;
                            }),
                          );
                        },
                        child: Text(
                          'Update to ${updateState.availableRelease!.tagName}',
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRulesTab({
    required HomeSnapshot snapshot,
    required bool isDark,
    required Color ink,
    required Color mutedInk,
    required Color accent,
    required Color outline,
  }) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Auto-sync Rules', style: AppTypography.displayTitle(ink)),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.separated(
              itemCount: snapshot.folders.length,
              separatorBuilder: (_, __) =>
                  Divider(height: 1, thickness: 1, color: outline),
              itemBuilder: (BuildContext context, int index) {
                final FolderSummary folder = snapshot.folders[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: <Widget>[
                      EditorialFolderGlyph(
                        iconName: folder.iconName,
                        inkColor: ink,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              folder.name,
                              style: AppTypography.cardTitle(ink).copyWith(
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              folder.autoSyncEnabled
                                  ? 'Auto-sync on LAN'
                                  : 'Manual only',
                              style: TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 12,
                                color: mutedInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: folder.autoSyncEnabled,
                        activeThumbColor: accent,
                        onChanged: (bool value) {
                          unawaited(
                            ref
                                .read(homeControllerProvider.notifier)
                                .toggleFolderAutoSync(
                                  folderId: folder.id,
                                  enabled: value,
                                ),
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openCreateFolderSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => CreateFolderSheet(
        onCreate: ({
          required String name,
          required String colorHex,
          required String iconName,
        }) async {
          await ref.read(homeControllerProvider.notifier).createFolder(
                name: name,
                colorHex: colorHex,
              );
        },
      ),
    );
  }
}

class _HeroSessionCard extends StatelessWidget {
  const _HeroSessionCard({
    required this.status,
    required this.isDark,
    required this.ink,
    required this.mutedInk,
    required this.accent,
    required this.outline,
    required this.onAction,
  });

  final LaptopLinkStatus status;
  final bool isDark;
  final Color ink;
  final Color mutedInk;
  final Color accent;
  final Color outline;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final bool isServing = status == LaptopLinkStatus.servingOnLan;

    final (String title, String buttonLabel) = switch (status) {
      LaptopLinkStatus.idle => ('Local session idle', 'Serve'),
      LaptopLinkStatus.servingOnLan => ('Serving on LAN', 'Pause'),
      LaptopLinkStatus.paused => ('Session paused', 'Resume'),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: outline),
      ),
      child: Row(
        children: <Widget>[
          HeroLinkIllustration(
            inkColor: ink,
            accentColor: accent,
            isServing: isServing,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: AppTypography.cardTitle(ink).copyWith(fontSize: 17),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor:
                        isDark ? AppColors.darkSurface : AppColors.lightSurface,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: onAction,
                  child: Text(buttonLabel),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorialBottomNav extends StatelessWidget {
  const _EditorialBottomNav({
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final Color outline =
        isDark ? AppColors.darkOutline : AppColors.lightOutline;
    final Color active = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final Color inactive =
        isDark ? AppColors.darkMutedInk : AppColors.lightMutedInk;

    const List<String> labels = <String>['Library', 'Devices', 'Rules'];

    return Container(
      decoration: BoxDecoration(
        color: bg,
        border: Border(top: BorderSide(color: outline)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: List<Widget>.generate(labels.length, (int i) {
              final bool selected = i == currentIndex;
              final Color color = selected ? active : inactive;
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      EditorialNavGlyph(index: i, color: color),
                      const SizedBox(height: 4),
                      Text(
                        labels[i],
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 11,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w500,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
