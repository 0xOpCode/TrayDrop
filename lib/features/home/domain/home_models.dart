import 'package:flutter/foundation.dart';

enum LaptopLinkStatus {
  idle,
  servingOnLan,
  paused,
}

@immutable
class FolderSummary {
  const FolderSummary({
    required this.id,
    required this.name,
    required this.iconName,
    required this.colorHex,
    required this.fileCount,
    required this.lastUsedAt,
    required this.autoSyncEnabled,
  });

  final String id;
  final String name;
  final String iconName;
  final String colorHex;
  final int fileCount;
  final DateTime lastUsedAt;
  final bool autoSyncEnabled;

  FolderSummary copyWith({
    String? id,
    String? name,
    String? iconName,
    String? colorHex,
    int? fileCount,
    DateTime? lastUsedAt,
    bool? autoSyncEnabled,
  }) {
    return FolderSummary(
      id: id ?? this.id,
      name: name ?? this.name,
      iconName: iconName ?? this.iconName,
      colorHex: colorHex ?? this.colorHex,
      fileCount: fileCount ?? this.fileCount,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      autoSyncEnabled: autoSyncEnabled ?? this.autoSyncEnabled,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is FolderSummary &&
        other.id == id &&
        other.name == name &&
        other.iconName == iconName &&
        other.colorHex == colorHex &&
        other.fileCount == fileCount &&
        other.lastUsedAt == lastUsedAt &&
        other.autoSyncEnabled == autoSyncEnabled;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        iconName,
        colorHex,
        fileCount,
        lastUsedAt,
        autoSyncEnabled,
      );
}

@immutable
class RecentFileItem {
  const RecentFileItem({
    required this.id,
    required this.folderId,
    required this.folderName,
    required this.displayName,
    required this.mimeType,
    required this.sizeBytes,
    required this.createdAt,
  });

  final String id;
  final String folderId;
  final String folderName;
  final String displayName;
  final String mimeType;
  final int sizeBytes;
  final DateTime createdAt;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is RecentFileItem &&
        other.id == id &&
        other.folderId == folderId &&
        other.folderName == folderName &&
        other.displayName == displayName &&
        other.mimeType == mimeType &&
        other.sizeBytes == sizeBytes &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        folderId,
        folderName,
        displayName,
        mimeType,
        sizeBytes,
        createdAt,
      );
}

@immutable
class HomeSnapshot {
  const HomeSnapshot({
    required this.linkStatus,
    required this.folders,
    required this.recentFiles,
  });

  final LaptopLinkStatus linkStatus;
  final List<FolderSummary> folders;
  final List<RecentFileItem> recentFiles;

  HomeSnapshot copyWith({
    LaptopLinkStatus? linkStatus,
    List<FolderSummary>? folders,
    List<RecentFileItem>? recentFiles,
  }) {
    return HomeSnapshot(
      linkStatus: linkStatus ?? this.linkStatus,
      folders: folders ?? this.folders,
      recentFiles: recentFiles ?? this.recentFiles,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is HomeSnapshot &&
        other.linkStatus == linkStatus &&
        listEquals(other.folders, folders) &&
        listEquals(other.recentFiles, recentFiles);
  }

  @override
  int get hashCode => Object.hash(
        linkStatus,
        Object.hashAll(folders),
        Object.hashAll(recentFiles),
      );
}
