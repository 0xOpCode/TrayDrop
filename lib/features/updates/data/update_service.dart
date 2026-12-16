import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:traydrop/features/updates/domain/release_info.dart';

abstract interface class UpdateService {
  Future<AppVersionInfo> getAppInfo();
  Future<ReleaseInfo?> checkForUpdate({required String currentVersion});
  Future<String> downloadApk(
    String url, {
    void Function(double progress)? onProgress,
  });
  Future<bool> canRequestPackageInstalls();
  Future<bool> openInstallPermissionSettings();
  Future<String> installApk(String apkPath);
  Future<bool> openReleaseUrl(String url);
  Future<DateTime?> getSnoozedUntil();
  Future<void> setSnoozedUntil(DateTime? until);
  Future<String?> getSkippedTag();
  Future<void> setSkippedTag(String? tag);
}

class GitHubUpdateService implements UpdateService {
  GitHubUpdateService();

  static const String latestReleaseApiUrl =
      'https://api.github.com/repos/0xOpCode/TrayDrop/releases/latest';

  static const String _compiledVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '0.1.0',
  );

  static const MethodChannel _channel = MethodChannel(
    'com.akashiverse.traydrop/updater',
  );

  static const Duration _requestTimeout = Duration(seconds: 15);
  static const String _prefsFileName = 'traydrop_update_prefs.json';

  static int compareVersions(String a, String b) {
    final List<int> partsA = _parseVersionParts(a);
    final List<int> partsB = _parseVersionParts(b);
    final int maxLen =
        partsA.length > partsB.length ? partsA.length : partsB.length;
    for (int i = 0; i < maxLen; i++) {
      final int segA = i < partsA.length ? partsA[i] : 0;
      final int segB = i < partsB.length ? partsB[i] : 0;
      if (segA != segB) {
        return segA.compareTo(segB);
      }
    }
    return 0;
  }

  static List<int> _parseVersionParts(String raw) {
    String normalized = raw.trim();
    if (normalized.startsWith('v') || normalized.startsWith('V')) {
      normalized = normalized.substring(1);
    }
    final int plusIndex = normalized.indexOf('+');
    if (plusIndex != -1) {
      normalized = normalized.substring(0, plusIndex);
    }
    final int dashIndex = normalized.indexOf('-');
    if (dashIndex != -1) {
      normalized = normalized.substring(0, dashIndex);
    }
    if (normalized.isEmpty) {
      return <int>[0];
    }
    return normalized
        .split('.')
        .map((String s) => int.tryParse(s.trim()) ?? 0)
        .toList();
  }

  static ReleaseInfo? parseReleaseJson(
    Map<String, Object?> json, {
    required String currentVersion,
  }) {
    final Object? tagRaw = json['tag_name'];
    if (tagRaw is! String || tagRaw.trim().isEmpty) {
      return null;
    }
    final String tagName = tagRaw.trim();
    final String remoteVersion =
        tagName.startsWith('v') || tagName.startsWith('V')
            ? tagName.substring(1)
            : tagName;

    if (compareVersions(remoteVersion, currentVersion) <= 0) {
      return null;
    }

    final Object? assetsRaw = json['assets'];
    if (assetsRaw is! List<Object?>) {
      return null;
    }

    String? preferredUrl;
    int preferredSize = 0;
    String? fallbackUrl;
    int fallbackSize = 0;

    for (final Object? item in assetsRaw) {
      if (item is! Map<Object?, Object?>) {
        continue;
      }
      final Object? nameRaw = item['name'];
      final Object? urlRaw = item['browser_download_url'];
      final Object? sizeRaw = item['size'];
      if (nameRaw is! String ||
          urlRaw is! String ||
          urlRaw.trim().isEmpty) {
        continue;
      }
      final String name = nameRaw.trim();
      final String url = urlRaw.trim();
      final int size = sizeRaw is int ? sizeRaw : 0;

      if (name.endsWith('arm64-v8a-release.apk')) {
        preferredUrl = url;
        preferredSize = size;
        break;
      }
      if (name.endsWith('.apk') && fallbackUrl == null) {
        fallbackUrl = url;
        fallbackSize = size;
      }
    }

    final String? apkUrl = preferredUrl ?? fallbackUrl;
    if (apkUrl == null || apkUrl.isEmpty) {
      return null;
    }

    final String body = json['body'] is String ? json['body']! as String : '';
    final String htmlUrl =
        json['html_url'] is String ? json['html_url']! as String : '';
    final Object? publishedRaw = json['published_at'];
    final DateTime? publishedAt =
        publishedRaw is String ? DateTime.tryParse(publishedRaw) : null;

    return ReleaseInfo(
      tagName: tagName,
      version: remoteVersion,
      body: body,
      apkDownloadUrl: apkUrl,
      apkSizeBytes: preferredUrl != null ? preferredSize : fallbackSize,
      htmlUrl: htmlUrl,
      publishedAt: publishedAt,
    );
  }

  @override
  Future<AppVersionInfo> getAppInfo() async {
    try {
      final Map<Object?, Object?>? result =
          await _channel.invokeMapMethod<Object?, Object?>('getAppInfo');
      if (result != null) {
        final Object? versionNameRaw = result['versionName'];
        final Object? versionCodeRaw = result['versionCode'];
        final Object? cacheDirRaw = result['cacheDirPath'];
        final Object? selfInstallerRaw = result['isSelfInstaller'];
        return AppVersionInfo(
          versionName: versionNameRaw is String && versionNameRaw.isNotEmpty
              ? versionNameRaw
              : _compiledVersion,
          versionCode: versionCodeRaw is int ? versionCodeRaw : 1,
          cacheDirPath: cacheDirRaw is String && cacheDirRaw.isNotEmpty
              ? cacheDirRaw
              : Directory.systemTemp.path,
          isSelfInstaller: selfInstallerRaw is bool && selfInstallerRaw,
        );
      }
    } on MissingPluginException {
      // Fallback for non-Android or test environments.
    } on PlatformException {
      // Fallback for non-Android or test environments.
    }
    return AppVersionInfo(
      versionName: _compiledVersion,
      versionCode: 1,
      cacheDirPath: Directory.systemTemp.path,
      isSelfInstaller: false,
    );
  }

  @override
  Future<ReleaseInfo?> checkForUpdate({required String currentVersion}) async {
    final HttpClient client = HttpClient()
      ..connectionTimeout = _requestTimeout;
    try {
      final Uri uri = Uri.parse(latestReleaseApiUrl);
      final HttpClientRequest request =
          await client.getUrl(uri).timeout(_requestTimeout);
      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/vnd.github+json',
      );
      request.headers.set(HttpHeaders.userAgentHeader, 'TrayDrop-Android');

      final HttpClientResponse response =
          await request.close().timeout(_requestTimeout);
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        return null;
      }

      final String body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(_requestTimeout);
      final Object? decoded = jsonDecode(body);
      if (decoded is! Map<Object?, Object?>) {
        return null;
      }
      final Map<String, Object?> typedMap = <String, Object?>{};
      for (final MapEntry<Object?, Object?> entry in decoded.entries) {
        if (entry.key is String) {
          typedMap[entry.key! as String] = entry.value;
        }
      }
      return parseReleaseJson(typedMap, currentVersion: currentVersion);
    } on TimeoutException {
      return null;
    } on Object {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<String> downloadApk(
    String url, {
    void Function(double progress)? onProgress,
  }) async {
    final AppVersionInfo appInfo = await getAppInfo();
    final Directory cacheDir = Directory(appInfo.cacheDirPath);
    if (!cacheDir.existsSync()) {
      cacheDir.createSync(recursive: true);
    }

    _cleanupStaleApks(cacheDir);

    final int timestamp = DateTime.now().millisecondsSinceEpoch;
    final File targetFile = File(
      '${cacheDir.path}${Platform.pathSeparator}'
      'traydrop_update_$timestamp.apk',
    );

    final HttpClient client = HttpClient()
      ..connectionTimeout = _requestTimeout;
    IOSink? sink;
    try {
      final HttpClientRequest request =
          await client.getUrl(Uri.parse(url)).timeout(_requestTimeout);
      request.headers.set(HttpHeaders.userAgentHeader, 'TrayDrop-Android');

      final HttpClientResponse response =
          await request.close().timeout(_requestTimeout);
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw HttpException(
          'Download failed with HTTP ${response.statusCode}',
          uri: Uri.parse(url),
        );
      }

      final int totalBytes = response.contentLength;
      int receivedBytes = 0;
      sink = targetFile.openWrite();

      await for (final List<int> chunk in response) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        if (totalBytes > 0 && onProgress != null) {
          final double progress = (receivedBytes / totalBytes).clamp(0.0, 1.0);
          onProgress(progress);
        }
      }

      await sink.flush();
      await sink.close();
      sink = null;

      if (!targetFile.existsSync() || targetFile.lengthSync() == 0) {
        throw const FileSystemException('Downloaded APK file is empty.');
      }

      onProgress?.call(1.0);
      return targetFile.path;
    } finally {
      await sink?.close();
      client.close(force: true);
    }
  }

  void _cleanupStaleApks(Directory cacheDir) {
    try {
      for (final FileSystemEntity entity in cacheDir.listSync()) {
        if (entity is File) {
          final String name = entity.uri.pathSegments.isNotEmpty
              ? entity.uri.pathSegments.last
              : '';
          if (name.startsWith('traydrop_update_') && name.endsWith('.apk')) {
            entity.deleteSync();
          }
        }
      }
    } on Object {
      // Best-effort cleanup of stale APKs.
    }
  }

  @override
  Future<bool> canRequestPackageInstalls() async {
    try {
      final bool? result = await _channel.invokeMethod<bool>(
        'canRequestPackageInstalls',
      );
      return result ?? true;
    } on MissingPluginException {
      return !Platform.isAndroid;
    } on PlatformException {
      return !Platform.isAndroid;
    }
  }

  @override
  Future<bool> openInstallPermissionSettings() async {
    try {
      final bool? result = await _channel.invokeMethod<bool>(
        'openInstallPermissionSettings',
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<String> installApk(String apkPath) async {
    final String? result = await _channel.invokeMethod<String>(
      'installApk',
      <String, Object?>{'apkPath': apkPath},
    );
    return result ?? 'unknown';
  }

  @override
  Future<bool> openReleaseUrl(String url) async {
    try {
      final bool? result = await _channel.invokeMethod<bool>(
        'openUrl',
        <String, Object?>{'url': url},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<File> _prefsFile() async {
    final AppVersionInfo info = await getAppInfo();
    return File(
      '${info.cacheDirPath}${Platform.pathSeparator}$_prefsFileName',
    );
  }

  Future<Map<String, Object?>> _readPrefs() async {
    try {
      final File file = await _prefsFile();
      if (!file.existsSync()) {
        return <String, Object?>{};
      }
      final String raw = file.readAsStringSync();
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<Object?, Object?>) {
        return <String, Object?>{};
      }
      final Map<String, Object?> result = <String, Object?>{};
      for (final MapEntry<Object?, Object?> entry in decoded.entries) {
        if (entry.key is String) {
          result[entry.key! as String] = entry.value;
        }
      }
      return result;
    } on Object {
      return <String, Object?>{};
    }
  }

  Future<void> _writePrefs(Map<String, Object?> prefs) async {
    try {
      final File file = await _prefsFile();
      if (!file.parent.existsSync()) {
        file.parent.createSync(recursive: true);
      }
      file.writeAsStringSync(jsonEncode(prefs));
    } on Object {
      // Best-effort preference persistence.
    }
  }

  @override
  Future<DateTime?> getSnoozedUntil() async {
    final Map<String, Object?> prefs = await _readPrefs();
    final Object? raw = prefs['snoozedUntil'];
    if (raw is String) {
      return DateTime.tryParse(raw);
    }
    return null;
  }

  @override
  Future<void> setSnoozedUntil(DateTime? until) async {
    final Map<String, Object?> prefs = await _readPrefs();
    if (until == null) {
      prefs.remove('snoozedUntil');
    } else {
      prefs['snoozedUntil'] = until.toIso8601String();
    }
    await _writePrefs(prefs);
  }

  @override
  Future<String?> getSkippedTag() async {
    final Map<String, Object?> prefs = await _readPrefs();
    final Object? raw = prefs['skippedTag'];
    return raw is String ? raw : null;
  }

  @override
  Future<void> setSkippedTag(String? tag) async {
    final Map<String, Object?> prefs = await _readPrefs();
    if (tag == null) {
      prefs.remove('skippedTag');
    } else {
      prefs['skippedTag'] = tag;
    }
    await _writePrefs(prefs);
  }
}
