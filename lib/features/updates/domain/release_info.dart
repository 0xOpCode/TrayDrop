import 'package:flutter/foundation.dart';

@immutable
class ReleaseInfo {
  const ReleaseInfo({
    required this.tagName,
    required this.version,
    required this.body,
    required this.apkDownloadUrl,
    required this.apkSizeBytes,
    required this.htmlUrl,
    this.publishedAt,
  });

  final String tagName;
  final String version;
  final String body;
  final String apkDownloadUrl;
  final int apkSizeBytes;
  final String htmlUrl;
  final DateTime? publishedAt;
}

@immutable
class AppVersionInfo {
  const AppVersionInfo({
    required this.versionName,
    required this.versionCode,
    required this.cacheDirPath,
    required this.isSelfInstaller,
  });

  final String versionName;
  final int versionCode;
  final String cacheDirPath;
  final bool isSelfInstaller;
}
