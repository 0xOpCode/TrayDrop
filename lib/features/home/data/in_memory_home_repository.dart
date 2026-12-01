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
  LaptopLinkStatus _linkStatus;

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

  @override
  Future<Result<LaptopLinkStatus, AppFailure>> setLinkStatus(
    LaptopLinkStatus status,
  ) async {
    _linkStatus = status;
    return Ok<LaptopLinkStatus, AppFailure>(_linkStatus);
  }

  static List<FolderSummary> _defaultFolders() {
    final DateTime baseTime = DateTime(2026, 12, 1, 10, 0);
    return <FolderSummary>[
      FolderSummary(
        id: 'dbms',
        name: 'DBMS',
        iconName: 'storage',
        colorHex: '#C97349',
        fileCount: 14,
        lastUsedAt: baseTime,
        autoSyncEnabled: false,
      ),
      FolderSummary(
        id: 'os',
        name: 'Operating Systems',
        iconName: 'memory',
        colorHex: '#5E7245',
        fileCount: 9,
        lastUsedAt: baseTime.subtract(const Duration(hours: 2)),
        autoSyncEnabled: false,
      ),
      FolderSummary(
        id: 'cn',
        name: 'Computer Networks',
        iconName: 'lan',
        colorHex: '#5683B2',
        fileCount: 6,
        lastUsedAt: baseTime.subtract(const Duration(hours: 5)),
        autoSyncEnabled: false,
      ),
      FolderSummary(
        id: 'inbox',
        name: 'Inbox',
        iconName: 'inbox',
        colorHex: '#87867F',
        fileCount: 3,
        lastUsedAt: baseTime.subtract(const Duration(days: 1)),
        autoSyncEnabled: false,
      ),
    ];
  }

  static List<RecentFileItem> _defaultRecentFiles() {
    final DateTime baseTime = DateTime(2026, 12, 1, 10, 0);
    return <RecentFileItem>[
      RecentFileItem(
        id: 'file_1',
        folderId: 'dbms',
        folderName: 'DBMS',
        displayName: 'DBMS_Unit3_2026-12-01.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 2516582,
        createdAt: baseTime.subtract(const Duration(minutes: 2)),
      ),
      RecentFileItem(
        id: 'file_2',
        folderId: 'os',
        folderName: 'Operating Systems',
        displayName: 'OS_Deadlocks_Notes.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 1153434,
        createdAt: baseTime.subtract(const Duration(hours: 1)),
      ),
      RecentFileItem(
        id: 'file_3',
        folderId: 'cn',
        folderName: 'Computer Networks',
        displayName: 'CN_TCP_Congestion.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 860160,
        createdAt: baseTime.subtract(const Duration(days: 1)),
      ),
    ];
  }
}
