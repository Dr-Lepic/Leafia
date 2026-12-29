import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:leafia/core/constants/app_version.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Semantic version parsed from a release tag or `AppVersion.versionName`.
///
/// Supports standard `major.minor.patch` with optional `-prerelease` tags
/// (e.g. `0.2.0-beta.2`, `v1.0.0`, `1.2.3-rc.1+8`).
@immutable
class AppSemver implements Comparable<AppSemver> {
  const AppSemver({
    required this.major,
    required this.minor,
    required this.patch,
    this.prerelease = const <String>[],
  });

  final int major;
  final int minor;
  final int patch;
  final List<String> prerelease;

  bool get isPrerelease => prerelease.isNotEmpty;

  /// Parses strings like `v0.2.0-beta.2`, `0.2.0-beta.2+4`, or `1.0.0`.
  /// Returns `null` when [raw] does not start with `major.minor.patch`.
  static AppSemver? tryParse(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('v') || trimmed.startsWith('V')) {
      trimmed = trimmed.substring(1);
    }

    // Strip build metadata (`+4`) before comparing semantic versions.
    final plusIndex = trimmed.indexOf('+');
    if (plusIndex != -1) {
      trimmed = trimmed.substring(0, plusIndex);
    }

    String corePart = trimmed;
    List<String> preIdentifiers = const <String>[];
    final dashIndex = trimmed.indexOf('-');
    if (dashIndex != -1) {
      corePart = trimmed.substring(0, dashIndex);
      final rawPre = trimmed.substring(dashIndex + 1).trim();
      if (rawPre.isNotEmpty) {
        preIdentifiers = rawPre
            .split('.')
            .where((segment) => segment.isNotEmpty)
            .toList(growable: false);
      }
    }

    final segments = corePart.split('.');
    if (segments.length < 2 || segments.length > 3) return null;
    final major = int.tryParse(segments[0]);
    final minor = int.tryParse(segments[1]);
    final patch = segments.length == 3 ? int.tryParse(segments[2]) : 0;
    if (major == null || minor == null || patch == null) return null;
    if (major < 0 || minor < 0 || patch < 0) return null;

    return AppSemver(
      major: major,
      minor: minor,
      patch: patch,
      prerelease: preIdentifiers,
    );
  }

  bool isNewerThan(AppSemver other) => compareTo(other) > 0;

  @override
  int compareTo(AppSemver other) {
    final majorDiff = major.compareTo(other.major);
    if (majorDiff != 0) return majorDiff;
    final minorDiff = minor.compareTo(other.minor);
    if (minorDiff != 0) return minorDiff;
    final patchDiff = patch.compareTo(other.patch);
    if (patchDiff != 0) return patchDiff;

    // Stable release outranks any prerelease of the same major.minor.patch.
    if (!isPrerelease && !other.isPrerelease) return 0;
    if (!isPrerelease && other.isPrerelease) return 1;
    if (isPrerelease && !other.isPrerelease) return -1;

    final maxLen = prerelease.length > other.prerelease.length
        ? prerelease.length
        : other.prerelease.length;
    for (var i = 0; i < maxLen; i++) {
      if (i >= prerelease.length) return -1;
      if (i >= other.prerelease.length) return 1;
      final a = prerelease[i];
      final b = other.prerelease[i];
      if (a == b) continue;
      final aInt = int.tryParse(a);
      final bInt = int.tryParse(b);
      if (aInt != null && bInt != null) {
        return aInt.compareTo(bInt);
      }
      if (aInt != null) return -1;
      if (bInt != null) return 1;
      return a.compareTo(b);
    }
    return 0;
  }

  @override
  String toString() {
    final base = '$major.$minor.$patch';
    if (prerelease.isEmpty) return base;
    return '$base-${prerelease.join('.')}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSemver && compareTo(other) == 0;
  }

  @override
  int get hashCode => Object.hash(major, minor, patch, Object.hashAll(prerelease));
}

/// Structured line inside a cleaned-up GitHub release notes body.
enum ReleaseNoteBlockKind { heading, bullet, paragraph }

@immutable
class ReleaseNoteBlock {
  const ReleaseNoteBlock({required this.kind, required this.text});

  final ReleaseNoteBlockKind kind;
  final String text;
}

/// A downloadable Android release discovered from GitHub Releases.
@immutable
class AppUpdateRelease {
  const AppUpdateRelease({
    required this.tagName,
    required this.versionName,
    required this.version,
    required this.title,
    required this.releaseNotes,
    required this.isPrerelease,
    required this.apkDownloadUrl,
    required this.apkFileName,
    required this.apkSizeBytes,
    required this.htmlUrl,
    this.publishedAt,
  });

  final String tagName;
  final String versionName;
  final AppSemver version;
  final String title;
  final String releaseNotes;
  final bool isPrerelease;
  final String apkDownloadUrl;
  final String apkFileName;
  final int apkSizeBytes;
  final String htmlUrl;
  final DateTime? publishedAt;

  /// Human-readable download size (e.g., `24.8 MB`).
  String get formattedSize => formatUpdateBytes(apkSizeBytes);

  /// Parses the release body into clean headings, bullets, and paragraphs.
  List<ReleaseNoteBlock> get noteBlocks => parseReleaseNoteBlocks(releaseNotes);
}

/// Result of checking GitHub Releases for a newer Leafia build.
enum AppUpdateCheckStatus {
  updateAvailable,
  upToDate,
  ignoredByUser,
  throttled,
  unsupportedPlatform,
  error,
}

@immutable
class AppUpdateCheckResult {
  const AppUpdateCheckResult({
    required this.status,
    this.release,
    this.errorMessage,
  });

  const AppUpdateCheckResult.upToDate()
    : status = AppUpdateCheckStatus.upToDate,
      release = null,
      errorMessage = null;

  const AppUpdateCheckResult.throttled()
    : status = AppUpdateCheckStatus.throttled,
      release = null,
      errorMessage = null;

  const AppUpdateCheckResult.unsupportedPlatform()
    : status = AppUpdateCheckStatus.unsupportedPlatform,
      release = null,
      errorMessage = null;

  const AppUpdateCheckResult.available(AppUpdateRelease this.release)
    : status = AppUpdateCheckStatus.updateAvailable,
      errorMessage = null;

  const AppUpdateCheckResult.ignored(AppUpdateRelease this.release)
    : status = AppUpdateCheckStatus.ignoredByUser,
      errorMessage = null;

  const AppUpdateCheckResult.error(String this.errorMessage)
    : status = AppUpdateCheckStatus.error,
      release = null;

  final AppUpdateCheckStatus status;
  final AppUpdateRelease? release;
  final String? errorMessage;

  bool get hasUpdate =>
      status == AppUpdateCheckStatus.updateAvailable && release != null;
}

/// Progress snapshot emitted while streaming an APK download.
@immutable
class AppUpdateDownloadProgress {
  const AppUpdateDownloadProgress({
    required this.receivedBytes,
    required this.totalBytes,
  });

  final int receivedBytes;
  final int totalBytes;

  /// Returns `0.0..1.0`, or `null` when total length is unknown.
  double? get fraction {
    if (totalBytes <= 0) return null;
    final ratio = receivedBytes / totalBytes;
    if (ratio < 0) return 0;
    if (ratio > 1) return 1;
    return ratio;
  }

  int? get percent {
    final f = fraction;
    if (f == null) return null;
    return (f * 100).round();
  }
}

/// Cooperative cancellation token for in-flight APK downloads.
class UpdateCancellationToken {
  bool _isCancelled = false;
  VoidCallback? _onCancel;

  bool get isCancelled => _isCancelled;

  void attach(VoidCallback onCancel) {
    if (_isCancelled) {
      onCancel();
      return;
    }
    _onCancel = onCancel;
  }

  void cancel() {
    if (_isCancelled) return;
    _isCancelled = true;
    final callback = _onCancel;
    _onCancel = null;
    callback?.call();
  }
}

/// Thrown when the user cancels an active APK download.
class UpdateDownloadCancelledException implements Exception {
  const UpdateDownloadCancelledException();
}

/// Outcome of requesting Android to install a downloaded APK.
enum ApkInstallLaunchResult {
  launched,
  needsPermission,
  unsupportedPlatform,
  failed,
}

/// Native platform bridge for Android PackageInstaller handoff.
abstract interface class AppUpdateInstaller {
  bool get isSupportedPlatform;

  Future<bool> canRequestPackageInstalls();

  Future<bool> openUnknownSourcesSettings();

  Future<bool> installApk(String filePath);
}

/// Production Android `MethodChannel` implementation backed by `MainActivity.kt`.
class MethodChannelAppUpdateInstaller implements AppUpdateInstaller {
  const MethodChannelAppUpdateInstaller({
    this.channel = const MethodChannel(channelName),
    this.supportedOverride,
  });

  static const String channelName = 'com.leafia.leafia/app_updater';

  final MethodChannel channel;
  final bool? supportedOverride;

  @override
  bool get isSupportedPlatform =>
      supportedOverride ?? (!kIsWeb && Platform.isAndroid);

  @override
  Future<bool> canRequestPackageInstalls() async {
    if (!isSupportedPlatform) return false;
    try {
      final result = await channel.invokeMethod<bool>(
        'canRequestPackageInstalls',
      );
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> openUnknownSourcesSettings() async {
    if (!isSupportedPlatform) return false;
    try {
      final result = await channel.invokeMethod<bool>(
        'openUnknownSourcesSettings',
      );
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> installApk(String filePath) async {
    if (!isSupportedPlatform) return false;
    try {
      final result = await channel.invokeMethod<bool>(
        'installApk',
        <String, Object?>{'filePath': filePath},
      );
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

/// Formats byte counts cleanly for tabular progress and download size chips.
String formatUpdateBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  const kb = 1024;
  const mb = 1024 * 1024;
  if (bytes >= mb) {
    return '${(bytes / mb).toStringAsFixed(1)} MB';
  }
  if (bytes >= kb) {
    return '${(bytes / kb).round()} KB';
  }
  return '$bytes B';
}

/// Turns raw GitHub Release markdown into calm, readable botanical release notes.
List<ReleaseNoteBlock> parseReleaseNoteBlocks(String raw) {
  final normalized = raw.replaceAll('\r\n', '\n').trim();
  if (normalized.isEmpty) {
    return const <ReleaseNoteBlock>[
      ReleaseNoteBlock(
        kind: ReleaseNoteBlockKind.paragraph,
        text: 'General stability improvements and botanical polish.',
      ),
    ];
  }

  final blocks = <ReleaseNoteBlock>[];
  for (final rawLine in normalized.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    // Skip GitHub's raw auto-generated compare URL footer line.
    if (line.toLowerCase().contains('full changelog') &&
        line.contains('http')) {
      continue;
    }

    if (line.startsWith('#')) {
      final cleanedHeading = _stripInlineMarkdown(
        line.replaceFirst(RegExp(r'^#+\s*'), ''),
      );
      if (cleanedHeading.isNotEmpty) {
        blocks.add(
          ReleaseNoteBlock(
            kind: ReleaseNoteBlockKind.heading,
            text: cleanedHeading,
          ),
        );
      }
      continue;
    }

    if (line.startsWith('- ') || line.startsWith('* ') || line.startsWith('• ')) {
      final bulletBody = _cleanGithubBullet(line.substring(2).trim());
      if (bulletBody.isNotEmpty) {
        blocks.add(
          ReleaseNoteBlock(
            kind: ReleaseNoteBlockKind.bullet,
            text: bulletBody,
          ),
        );
      }
      continue;
    }

    final cleanedParagraph = _stripInlineMarkdown(line);
    if (cleanedParagraph.isNotEmpty) {
      blocks.add(
        ReleaseNoteBlock(
          kind: ReleaseNoteBlockKind.paragraph,
          text: cleanedParagraph,
        ),
      );
    }
  }

  if (blocks.isEmpty) {
    return const <ReleaseNoteBlock>[
      ReleaseNoteBlock(
        kind: ReleaseNoteBlockKind.paragraph,
        text: 'General stability improvements and botanical polish.',
      ),
    ];
  }
  return blocks;
}

String _cleanGithubBullet(String raw) {
  // Trim trailing "by @user in https://github.com/..." generated by GitHub.
  var text = raw.replaceAll(
    RegExp(r'\s+by\s+@[A-Za-z0-9_-]+\s+in\s+https?://\S+$'),
    '',
  );
  text = text.replaceAll(RegExp(r'\s+in\s+https?://\S+$'), '');
  return _stripInlineMarkdown(text);
}

String _stripInlineMarkdown(String raw) {
  var text = raw;
  // Convert markdown links `[label](url)` -> `label`.
  text = text.replaceAllMapped(
    RegExp(r'\[([^\]]+)\]\((https?://[^)]+)\)'),
    (match) => match.group(1) ?? '',
  );
  text = text.replaceAll('**', '').replaceAll('__', '').replaceAll('`', '');
  return text.trim();
}

/// Offline-safe, self-contained GitHub Releases in-app updater for Android.
class AppUpdateService {
  AppUpdateService({
    http.Client? httpClient,
    AppUpdateInstaller? installer,
    Future<Directory> Function()? tempDirectoryProvider,
    DateTime Function()? clock,
    this.currentVersionName = AppVersion.versionName,
    this.repositoryOwner = defaultRepositoryOwner,
    this.repositoryName = defaultRepositoryName,
    this.autoCheckInterval = defaultAutoCheckInterval,
    this.networkTimeout = defaultNetworkTimeout,
  }) : _httpClient = httpClient ?? http.Client(),
       _ownsHttpClient = httpClient == null,
       _installer = installer ?? const MethodChannelAppUpdateInstaller(),
       _tempDirectoryProvider = tempDirectoryProvider ?? getTemporaryDirectory,
       _clock = clock ?? DateTime.now;

  static const String defaultRepositoryOwner = 'Dr-Lepic';
  static const String defaultRepositoryName = 'Leafia';
  static const Duration defaultAutoCheckInterval = Duration(hours: 6);
  static const Duration defaultNetworkTimeout = Duration(seconds: 12);
  static const Duration downloadIdleTimeout = Duration(seconds: 30);

  static const String includePrereleasesPrefsKey =
      'leafia_update_include_prereleases_v1';
  static const String ignoredTagPrefsKey = 'leafia_update_ignored_tag_v1';
  static const String lastCheckedMsPrefsKey = 'leafia_update_last_checked_ms_v1';

  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final AppUpdateInstaller _installer;
  final Future<Directory> Function() _tempDirectoryProvider;
  final DateTime Function() _clock;
  final String currentVersionName;
  final String repositoryOwner;
  final String repositoryName;
  final Duration autoCheckInterval;
  final Duration networkTimeout;

  bool get isInstallSupported => _installer.isSupportedPlatform;

  Uri get releasesApiUri => Uri.https(
    'api.github.com',
    '/repos/$repositoryOwner/$repositoryName/releases',
    const <String, String>{'per_page': '15'},
  );

  /// Loads whether beta prereleases are included (defaults to `true`).
  Future<bool> loadIncludePrereleases() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(includePrereleasesPrefsKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Persists the user's beta prerelease preference.
  Future<void> saveIncludePrereleases(bool includePrereleases) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(includePrereleasesPrefsKey, includePrereleases);
    } catch (_) {
      // Safe no-op if SharedPreferences channel is unavailable.
    }
  }

  /// Returns the release tag the user previously chose to ignore, if any.
  Future<String?> loadIgnoredTag() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final tag = prefs.getString(ignoredTagPrefsKey)?.trim();
      return (tag == null || tag.isEmpty) ? null : tag;
    } catch (_) {
      return null;
    }
  }

  /// Persists [tagName] so automatic checks won't prompt again for this release.
  Future<void> ignoreReleaseTag(String tagName) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(ignoredTagPrefsKey, tagName.trim());
    } catch (_) {
      // Safe no-op if SharedPreferences channel is unavailable.
    }
  }

  /// Clears any previously ignored release tag.
  Future<void> clearIgnoredTag() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(ignoredTagPrefsKey);
    } catch (_) {
      // Safe no-op if SharedPreferences channel is unavailable.
    }
  }

  Future<DateTime?> _loadLastCheckedAt() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final millis = prefs.getInt(lastCheckedMsPrefsKey);
      if (millis == null) return null;
      return DateTime.fromMillisecondsSinceEpoch(millis);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveLastCheckedAt(DateTime timestamp) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(lastCheckedMsPrefsKey, timestamp.millisecondsSinceEpoch);
    } catch (_) {
      // Safe no-op if SharedPreferences channel is unavailable.
    }
  }

  /// Checks GitHub Releases for a newer Android APK build.
  ///
  /// When [manual] is `false`, respects [_autoCheckInterval] throttling and
  /// honors any previously ignored tag. When [manual] is `true`, always checks
  /// immediately and surfaces the update even if it was previously ignored.
  Future<AppUpdateCheckResult> checkForUpdate({
    required bool includePrereleases,
    bool manual = false,
  }) async {
    final now = _clock();
    if (!manual) {
      final lastChecked = await _loadLastCheckedAt();
      if (lastChecked != null &&
          now.difference(lastChecked) < autoCheckInterval) {
        return const AppUpdateCheckResult.throttled();
      }
    }

    final currentSemver = AppSemver.tryParse(currentVersionName);
    if (currentSemver == null) {
      return const AppUpdateCheckResult.upToDate();
    }

    try {
      final response = await _httpClient
          .get(
            releasesApiUri,
            headers: <String, String>{
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'Leafia/$currentVersionName',
            },
          )
          .timeout(networkTimeout);

      if (response.statusCode == 403 || response.statusCode == 429) {
        return const AppUpdateCheckResult.error(
          'GitHub rate limit reached. Try checking again in a few minutes.',
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return AppUpdateCheckResult.error(
          'Could not reach GitHub Releases (HTTP ${response.statusCode}).',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        return const AppUpdateCheckResult.error(
          'Unexpected response while reading GitHub Releases.',
        );
      }

      await _saveLastCheckedAt(now);

      final newest = selectNewestRelease(
        releasesJson: decoded,
        currentVersion: currentSemver,
        includePrereleases: includePrereleases,
      );
      if (newest == null) {
        return const AppUpdateCheckResult.upToDate();
      }

      if (!manual) {
        final ignoredTag = await loadIgnoredTag();
        if (ignoredTag != null && ignoredTag == newest.tagName) {
          return AppUpdateCheckResult.ignored(newest);
        }
      }

      return AppUpdateCheckResult.available(newest);
    } on TimeoutException {
      return const AppUpdateCheckResult.error(
        'Connection timed out while checking for updates.',
      );
    } on SocketException {
      return const AppUpdateCheckResult.error(
        'You appear to be offline. Connect to the internet to check for updates.',
      );
    } on http.ClientException {
      return const AppUpdateCheckResult.error(
        'Could not connect to GitHub. Check your internet connection and retry.',
      );
    } catch (_) {
      return const AppUpdateCheckResult.error(
        'Could not check for updates right now. Please try again later.',
      );
    }
  }

  /// Parses raw GitHub releases JSON and returns the newest APK release newer
  /// than [currentVersion], or `null` if Leafia is already up to date.
  static AppUpdateRelease? selectNewestRelease({
    required List<dynamic> releasesJson,
    required AppSemver currentVersion,
    required bool includePrereleases,
  }) {
    AppUpdateRelease? best;
    for (final entry in releasesJson) {
      if (entry is! Map<String, dynamic>) continue;
      final isDraft = entry['draft'] == true;
      if (isDraft) continue;

      final tagName = (entry['tag_name'] as String?)?.trim() ?? '';
      if (tagName.isEmpty) continue;
      final parsedVersion = AppSemver.tryParse(tagName);
      if (parsedVersion == null) continue;

      final isPrerelease =
          entry['prerelease'] == true || parsedVersion.isPrerelease;
      if (isPrerelease && !includePrereleases) continue;
      if (!parsedVersion.isNewerThan(currentVersion)) continue;

      final apkAsset = _pickApkAsset(entry['assets']);
      if (apkAsset == null) continue;

      final rawTitle = (entry['name'] as String?)?.trim();
      final title = (rawTitle == null || rawTitle.isEmpty)
          ? 'Leafia $tagName'
          : rawTitle;
      final body = (entry['body'] as String?) ?? '';
      final htmlUrl = (entry['html_url'] as String?)?.trim() ?? '';
      final publishedRaw = entry['published_at'] as String?;
      final publishedAt =
          publishedRaw != null ? DateTime.tryParse(publishedRaw) : null;

      final candidate = AppUpdateRelease(
        tagName: tagName,
        versionName: parsedVersion.toString(),
        version: parsedVersion,
        title: title,
        releaseNotes: body,
        isPrerelease: isPrerelease,
        apkDownloadUrl: apkAsset.downloadUrl,
        apkFileName: apkAsset.fileName,
        apkSizeBytes: apkAsset.sizeBytes,
        htmlUrl: htmlUrl,
        publishedAt: publishedAt,
      );

      if (best == null || candidate.version.isNewerThan(best.version)) {
        best = candidate;
      }
    }
    return best;
  }

  static ({String downloadUrl, String fileName, int sizeBytes})? _pickApkAsset(
    Object? rawAssets,
  ) {
    if (rawAssets is! List) return null;
    Map<String, dynamic>? fallbackAsset;

    for (final item in rawAssets) {
      if (item is! Map<String, dynamic>) continue;
      final name = (item['name'] as String?)?.trim() ?? '';
      final url = (item['browser_download_url'] as String?)?.trim() ?? '';
      if (!name.toLowerCase().endsWith('.apk')) continue;
      if (!isTrustedGithubDownloadUrl(url)) continue;

      if (name.toLowerCase().contains('release')) {
        return (
          downloadUrl: url,
          fileName: name,
          sizeBytes: (item['size'] as num?)?.toInt() ?? 0,
        );
      }
      fallbackAsset ??= item;
    }

    if (fallbackAsset == null) return null;
    return (
      downloadUrl: (fallbackAsset['browser_download_url'] as String).trim(),
      fileName: (fallbackAsset['name'] as String).trim(),
      sizeBytes: (fallbackAsset['size'] as num?)?.toInt() ?? 0,
    );
  }

  /// Ensures APK downloads only originate from HTTPS GitHub hosts.
  static bool isTrustedGithubDownloadUrl(String rawUrl) {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || uri.scheme != 'https') return false;
    final host = uri.host.toLowerCase();
    return host == 'github.com' ||
        host.endsWith('.github.com') ||
        host == 'githubusercontent.com' ||
        host.endsWith('.githubusercontent.com');
  }

  /// Streams [release]'s APK into `<tempDir>/updates/` and returns the saved
  /// [File]. Emits progress updates via [onProgress] and honors [cancellation].
  Future<File> downloadReleaseApk(
    AppUpdateRelease release, {
    void Function(AppUpdateDownloadProgress progress)? onProgress,
    UpdateCancellationToken? cancellation,
  }) async {
    if (!isTrustedGithubDownloadUrl(release.apkDownloadUrl)) {
      throw const FormatException('Untrusted APK download URL.');
    }

    final tempDir = await _tempDirectoryProvider();
    final updatesDir = Directory(p.join(tempDir.path, 'updates'));
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }

    final safeName = _sanitizeApkFileName(release.apkFileName);
    final finalFile = File(p.join(updatesDir.path, safeName));
    final partFile = File(p.join(updatesDir.path, '$safeName.part'));

    // Clean stale downloads before writing a fresh APK.
    await _cleanStaleApkFiles(updatesDir, keepFileName: null);

    if (cancellation?.isCancelled == true) {
      throw const UpdateDownloadCancelledException();
    }

    final request = http.Request('GET', Uri.parse(release.apkDownloadUrl))
      ..headers['User-Agent'] = 'Leafia/$currentVersionName'
      ..headers['Accept'] = 'application/octet-stream';

    final streamed = await _httpClient.send(request).timeout(networkTimeout);
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw HttpException(
        'APK download failed (HTTP ${streamed.statusCode}).',
      );
    }

    final totalBytes = (streamed.contentLength != null &&
            streamed.contentLength! > 0)
        ? streamed.contentLength!
        : release.apkSizeBytes;

    final sink = partFile.openWrite();
    var receivedBytes = 0;
    final completer = Completer<void>();
    late final StreamSubscription<List<int>> subscription;

    cancellation?.attach(() {
      unawaited(subscription.cancel());
      if (!completer.isCompleted) {
        completer.completeError(const UpdateDownloadCancelledException());
      }
    });

    subscription = streamed.stream
        .timeout(downloadIdleTimeout)
        .listen(
          (chunk) {
            if (cancellation?.isCancelled == true) {
              unawaited(subscription.cancel());
              if (!completer.isCompleted) {
                completer.completeError(
                  const UpdateDownloadCancelledException(),
                );
              }
              return;
            }
            sink.add(chunk);
            receivedBytes += chunk.length;
            onProgress?.call(
              AppUpdateDownloadProgress(
                receivedBytes: receivedBytes,
                totalBytes: totalBytes,
              ),
            );
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!completer.isCompleted) {
              completer.completeError(error, stackTrace);
            }
          },
          onDone: () {
            if (!completer.isCompleted) {
              completer.complete();
            }
          },
          cancelOnError: true,
        );

    try {
      await completer.future;
      await sink.flush();
      await sink.close();
    } catch (_) {
      await sink.close();
      if (await partFile.exists()) {
        await partFile.delete();
      }
      rethrow;
    }

    if (receivedBytes <= 0) {
      if (await partFile.exists()) {
        await partFile.delete();
      }
      throw const FormatException('Downloaded APK was empty.');
    }

    if (await finalFile.exists()) {
      await finalFile.delete();
    }
    return partFile.rename(finalFile.path);
  }

  /// Launches Android's system package installer for [apkFile], checking
  /// `REQUEST_INSTALL_PACKAGES` permission first on Android 8+.
  Future<ApkInstallLaunchResult> launchApkInstall(File apkFile) async {
    if (!_installer.isSupportedPlatform) {
      return ApkInstallLaunchResult.unsupportedPlatform;
    }
    if (!await apkFile.exists()) {
      return ApkInstallLaunchResult.failed;
    }
    final canInstall = await _installer.canRequestPackageInstalls();
    if (!canInstall) {
      return ApkInstallLaunchResult.needsPermission;
    }
    final launched = await _installer.installApk(apkFile.path);
    return launched
        ? ApkInstallLaunchResult.launched
        : ApkInstallLaunchResult.failed;
  }

  Future<bool> canRequestPackageInstalls() =>
      _installer.canRequestPackageInstalls();

  Future<bool> openUnknownSourcesSettings() =>
      _installer.openUnknownSourcesSettings();

  static String _sanitizeApkFileName(String rawName) {
    final base = p.basename(rawName).replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    if (base.isEmpty || !base.toLowerCase().endsWith('.apk')) {
      return 'leafia-update.apk';
    }
    return base;
  }

  Future<void> _cleanStaleApkFiles(
    Directory updatesDir, {
    required String? keepFileName,
  }) async {
    try {
      await for (final entity in updatesDir.list()) {
        if (entity is! File) continue;
        final name = p.basename(entity.path);
        if (keepFileName != null && name == keepFileName) continue;
        if (name.endsWith('.apk') || name.endsWith('.part')) {
          await entity.delete();
        }
      }
    } catch (_) {
      // Best-effort cache cleanup.
    }
  }

  void dispose() {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
  }
}
