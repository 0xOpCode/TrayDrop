import 'package:traydrop/core/result.dart';
import 'package:traydrop/features/home/domain/home_models.dart';
import 'package:traydrop/features/home/domain/home_repository.dart';

class InMemoryHomeRepository implements HomeRepository {
  InMemoryHomeRepository({
    List<FolderSummary>? initialFolders,
    List<RecentFileItem>? initialRecentFiles,
    LaptopLinkStatus initialLinkStatus = LaptopLinkStatus.idle,
  })  : _folders = List<FolderSummary>.from(
          initialFolders ?? _defaultFolders(),
        ),
        _recentFiles = List<RecentFileItem>.from(
          initialRecentFiles ?? _defaultRecentFiles(),
        ),
        _linkStatus = initialLinkStatus;

  final List<FolderSummary> _folders;
  final List<RecentFileItem> _recentFiles;
  final LaptopLinkStatus _linkStatus;

  @override
  Future<Result<HomeSnapshot, AppFailure>> loadHome() async {
    return Ok<HomeSnapshot, AppFailure>(
      HomeSnapshot(
        linkStatus: _linkStatus,
        folders: List<FolderSummary>.unmodifiable(_folders),
        recentFiles: List<RecentFileItem>.unmodifiable(_recentFiles),
      ),
    );
  }

  @override
  Future<Result<FolderSummary, AppFailure>> createFolder({
    required String name,
    required String colorHex,
  }) async {
    final String trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      return const Err<FolderSummary, AppFailure>(
        UnexpectedFailure('Folder name cannot be empty.'),
      );
    }

    final String normalizedName = trimmedName.toLowerCase();
    final bool duplicateExists = _folders.any(
      (FolderSummary folder) => folder.name.toLowerCase() == normalizedName,
    );
    if (duplicateExists) {
      return Err<FolderSummary, AppFailure>(
        UnexpectedFailure('Folder "$trimmedName" already exists.'),
      );
    }

    final DateTime now = DateTime.now();
    final FolderSummary created = FolderSummary(
      id: 'folder_${now.microsecondsSinceEpoch}',
      name: trimmedName,
      iconName: 'folder',
      colorHex: colorHex,
      fileCount: 0,
      lastUsedAt: now,
      autoSyncEnabled: false,
    );
    _folders.add(created);
    return Ok<FolderSummary, AppFailure>(created);
  }

  @override
  Future<Result<FolderSummary, AppFailure>> toggleFolderAutoSync({
    required String folderId,
    required bool enabled,
  }) async {
    final int index = _folders.indexWhere(
      (FolderSummary folder) => folder.id == folderId,
    );
    if (index == -1) {
      return Err<FolderSummary, AppFailure>(
        UnexpectedFailure('Folder "$folderId" not found.'),
      );
    }

    final FolderSummary updated = _folders[index].copyWith(
      autoSyncEnabled: enabled,
    );
    _folders[index] = updated;
    return Ok<FolderSummary, AppFailure>(updated);
  }

  static List<FolderSummary> _defaultFolders() {
    final DateTime baseTime = DateTime(2026, 12, 1, 10, 0);
    return <FolderSummary>[
      FolderSummary(
        id: 'inbox',
        name: 'Inbox',
        iconName: 'inbox',
        colorHex: '#4F46E5',
        fileCount: 3,
        lastUsedAt: baseTime,
        autoSyncEnabled: false,
      ),
      FolderSummary(
        id: 'dbms',
        name: 'DBMS',
        iconName: 'storage',
        colorHex: '#0EA5E9',
        fileCount: 4,
        lastUsedAt: baseTime.subtract(const Duration(hours: 2)),
        autoSyncEnabled: false,
      ),
      FolderSummary(
        id: 'os',
        name: 'OS',
        iconName: 'memory',
        colorHex: '#10B981',
        fileCount: 2,
        lastUsedAt: baseTime.subtract(const Duration(hours: 5)),
        autoSyncEnabled: false,
      ),
      FolderSummary(
        id: 'cn',
        name: 'CN',
        iconName: 'lan',
        colorHex: '#F59E0B',
        fileCount: 3,
        lastUsedAt: baseTime.subtract(const Duration(days: 1)),
        autoSyncEnabled: false,
      ),
      FolderSummary(
        id: 'dsa',
        name: 'DSA',
        iconName: 'account_tree',
        colorHex: '#EC4899',
        fileCount: 5,
        lastUsedAt: baseTime.subtract(const Duration(days: 2)),
        autoSyncEnabled: false,
      ),
    ];
  }

  static List<RecentFileItem> _defaultRecentFiles() {
    final DateTime baseTime = DateTime(2026, 12, 1, 10, 0);
    return <RecentFileItem>[
      RecentFileItem(
        id: 'file_1',
        folderId: 'inbox',
        folderName: 'Inbox',
        displayName: 'lecture_notes_week12.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 1450200,
        createdAt: baseTime.subtract(const Duration(minutes: 15)),
      ),
      RecentFileItem(
        id: 'file_2',
        folderId: 'dbms',
        folderName: 'DBMS',
        displayName: 'b_plus_tree_diagram.png',
        mimeType: 'image/png',
        sizeBytes: 482100,
        createdAt: baseTime.subtract(const Duration(hours: 2)),
      ),
      RecentFileItem(
        id: 'file_3',
        folderId: 'os',
        folderName: 'OS',
        displayName: 'process_scheduling_lab.c',
        mimeType: 'text/x-c',
        sizeBytes: 18432,
        createdAt: baseTime.subtract(const Duration(hours: 5)),
      ),
    ];
  }
}
