import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/core/services/app_update_service.dart';
import 'package:leafia/data/providers/database_providers.dart';

/// Whether automatic startup update checks should run on this host.
///
/// Defaults to `true` on Android and `false` on desktop/headless widget tests
/// unless explicitly overridden in tests.
final autoUpdateCheckEnabledProvider = Provider<bool>((ref) {
  return !kIsWeb && Platform.isAndroid;
});

/// Injectable [AppUpdateService] wired to the app clock.
final appUpdateServiceProvider = Provider<AppUpdateService>((ref) {
  final service = AppUpdateService(clock: ref.watch(todayClockProvider));
  ref.onDispose(service.dispose);
  return service;
});

/// Lifecycle stage of the in-app update workflow.
enum AppUpdatePhase {
  idle,
  checking,
  available,
  upToDate,
  downloading,
  needsInstallPermission,
  installing,
  error,
}

/// Immutable state driving both the automatic update popup and Settings controls.
@immutable
class AppUpdateState {
  const AppUpdateState({
    this.phase = AppUpdatePhase.idle,
    this.includePrereleases = true,
    this.availableRelease,
    this.downloadedApkPath,
    this.downloadProgress,
    this.errorMessage,
    this.promptNonce = 0,
  });

  final AppUpdatePhase phase;
  final bool includePrereleases;
  final AppUpdateRelease? availableRelease;
  final String? downloadedApkPath;
  final AppUpdateDownloadProgress? downloadProgress;
  final String? errorMessage;

  /// Incremented whenever a new popup presentation should be triggered.
  final int promptNonce;

  bool get isBusy =>
      phase == AppUpdatePhase.checking || phase == AppUpdatePhase.downloading;

  AppUpdateState copyWith({
    AppUpdatePhase? phase,
    bool? includePrereleases,
    AppUpdateRelease? availableRelease,
    bool clearAvailableRelease = false,
    String? downloadedApkPath,
    bool clearDownloadedApkPath = false,
    AppUpdateDownloadProgress? downloadProgress,
    bool clearDownloadProgress = false,
    String? errorMessage,
    bool clearErrorMessage = false,
    int? promptNonce,
  }) {
    return AppUpdateState(
      phase: phase ?? this.phase,
      includePrereleases: includePrereleases ?? this.includePrereleases,
      availableRelease: clearAvailableRelease
          ? null
          : (availableRelease ?? this.availableRelease),
      downloadedApkPath: clearDownloadedApkPath
          ? null
          : (downloadedApkPath ?? this.downloadedApkPath),
      downloadProgress: clearDownloadProgress
          ? null
          : (downloadProgress ?? this.downloadProgress),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      promptNonce: promptNonce ?? this.promptNonce,
    );
  }
}

/// Manages release checks, beta-channel preferences, APK downloads, and
/// Android PackageInstaller handoff.
class AppUpdateNotifier extends Notifier<AppUpdateState> {
  UpdateCancellationToken? _activeCancellation;
  bool _preferencesLoaded = false;

  @override
  AppUpdateState build() {
    ref.onDispose(() {
      _activeCancellation?.cancel();
      _activeCancellation = null;
    });
    return const AppUpdateState();
  }

  Future<bool> _ensurePreferencesLoaded() async {
    if (_preferencesLoaded) return state.includePrereleases;
    final includeBeta = await ref
        .read(appUpdateServiceProvider)
        .loadIncludePrereleases();
    _preferencesLoaded = true;
    state = state.copyWith(includePrereleases: includeBeta);
    return includeBeta;
  }

  /// Hydrates saved preferences without triggering a network request.
  Future<void> loadPreferences() async {
    await _ensurePreferencesLoaded();
  }

  /// Updates whether `-beta` prereleases are included in update checks.
  Future<void> setIncludePrereleases(bool includePrereleases) async {
    _preferencesLoaded = true;
    state = state.copyWith(includePrereleases: includePrereleases);
    await ref
        .read(appUpdateServiceProvider)
        .saveIncludePrereleases(includePrereleases);
  }

  /// Runs a silent, throttled startup update check.
  ///
  /// Never surfaces offline errors; only increments [AppUpdateState.promptNonce]
  /// when a non-ignored newer release is found.
  Future<AppUpdateCheckResult> checkOnStartup() async {
    final includeBeta = await _ensurePreferencesLoaded();
    if (state.phase == AppUpdatePhase.downloading) {
      return const AppUpdateCheckResult.throttled();
    }

    final result = await ref
        .read(appUpdateServiceProvider)
        .checkForUpdate(includePrereleases: includeBeta, manual: false);

    if (result.hasUpdate && result.release != null) {
      state = state.copyWith(
        phase: AppUpdatePhase.available,
        availableRelease: result.release,
        clearErrorMessage: true,
        clearDownloadProgress: true,
        promptNonce: state.promptNonce + 1,
      );
    }
    return result;
  }

  /// Runs an explicit user-triggered check (e.g. from Settings).
  Future<AppUpdateCheckResult> checkManually() async {
    final includeBeta = await _ensurePreferencesLoaded();
    if (state.phase == AppUpdatePhase.downloading) {
      return const AppUpdateCheckResult.throttled();
    }

    state = state.copyWith(
      phase: AppUpdatePhase.checking,
      clearErrorMessage: true,
    );

    final result = await ref
        .read(appUpdateServiceProvider)
        .checkForUpdate(includePrereleases: includeBeta, manual: true);

    switch (result.status) {
      case AppUpdateCheckStatus.updateAvailable:
        state = state.copyWith(
          phase: AppUpdatePhase.available,
          availableRelease: result.release,
          clearErrorMessage: true,
          clearDownloadProgress: true,
        );
      case AppUpdateCheckStatus.upToDate:
        state = state.copyWith(
          phase: AppUpdatePhase.upToDate,
          clearAvailableRelease: true,
          clearErrorMessage: true,
        );
      case AppUpdateCheckStatus.error:
        state = state.copyWith(
          phase: AppUpdatePhase.error,
          errorMessage: result.errorMessage,
        );
      case AppUpdateCheckStatus.ignoredByUser:
      case AppUpdateCheckStatus.throttled:
      case AppUpdateCheckStatus.unsupportedPlatform:
        state = state.copyWith(phase: AppUpdatePhase.idle);
    }
    return result;
  }

  /// Remembers [release.tagName] as ignored so startup checks stay quiet until
  /// a newer release is published.
  Future<void> ignoreAvailableRelease() async {
    final release = state.availableRelease;
    if (release != null) {
      await ref.read(appUpdateServiceProvider).ignoreReleaseTag(release.tagName);
    }
    state = state.copyWith(
      phase: AppUpdatePhase.idle,
      clearErrorMessage: true,
      clearDownloadProgress: true,
    );
  }

  /// Downloads the APK for the active [AppUpdateState.availableRelease] and
  /// hands it off to Android's package installer.
  Future<ApkInstallLaunchResult> startDownloadAndInstall() async {
    final release = state.availableRelease;
    if (release == null) return ApkInstallLaunchResult.failed;

    final service = ref.read(appUpdateServiceProvider);
    _activeCancellation?.cancel();
    final cancellation = UpdateCancellationToken();
    _activeCancellation = cancellation;

    state = state.copyWith(
      phase: AppUpdatePhase.downloading,
      downloadProgress: AppUpdateDownloadProgress(
        receivedBytes: 0,
        totalBytes: release.apkSizeBytes,
      ),
      clearErrorMessage: true,
    );

    try {
      final apkFile = await service.downloadReleaseApk(
        release,
        cancellation: cancellation,
        onProgress: (progress) {
          if (cancellation.isCancelled) return;
          state = state.copyWith(
            phase: AppUpdatePhase.downloading,
            downloadProgress: progress,
          );
        },
      );

      _activeCancellation = null;
      state = state.copyWith(
        downloadedApkPath: apkFile.path,
        downloadProgress: AppUpdateDownloadProgress(
          receivedBytes: release.apkSizeBytes > 0 ? release.apkSizeBytes : 1,
          totalBytes: release.apkSizeBytes > 0 ? release.apkSizeBytes : 1,
        ),
      );

      return await _launchDownloadedApk(apkFile);
    } on UpdateDownloadCancelledException {
      _activeCancellation = null;
      state = state.copyWith(
        phase: AppUpdatePhase.available,
        clearDownloadProgress: true,
        clearErrorMessage: true,
      );
      return ApkInstallLaunchResult.failed;
    } catch (_) {
      _activeCancellation = null;
      state = state.copyWith(
        phase: AppUpdatePhase.error,
        clearDownloadProgress: true,
        errorMessage:
            'Download interrupted. Check your connection and try again.',
      );
      return ApkInstallLaunchResult.failed;
    }
  }

  /// Cancels an active APK download cleanly.
  void cancelDownload() {
    _activeCancellation?.cancel();
    _activeCancellation = null;
    if (state.phase == AppUpdatePhase.downloading) {
      state = state.copyWith(
        phase: AppUpdatePhase.available,
        clearDownloadProgress: true,
        clearErrorMessage: true,
      );
    }
  }

  /// Opens Android's "Install unknown apps" Settings screen for Leafia.
  Future<bool> openInstallPermissionSettings() {
    return ref.read(appUpdateServiceProvider).openUnknownSourcesSettings();
  }

  /// Retries launching the already-downloaded APK (for example, right after
  /// returning from Android's "Install unknown apps" Settings screen).
  Future<ApkInstallLaunchResult> resumeInstallIfPermitted() async {
    final path = state.downloadedApkPath;
    if (path == null || path.isEmpty) {
      return ApkInstallLaunchResult.failed;
    }
    final file = File(path);
    if (!await file.exists()) {
      return startDownloadAndInstall();
    }
    return _launchDownloadedApk(file);
  }

  Future<ApkInstallLaunchResult> _launchDownloadedApk(File apkFile) async {
    final service = ref.read(appUpdateServiceProvider);
    final outcome = await service.launchApkInstall(apkFile);
    switch (outcome) {
      case ApkInstallLaunchResult.launched:
        state = state.copyWith(
          phase: AppUpdatePhase.installing,
          clearErrorMessage: true,
        );
      case ApkInstallLaunchResult.needsPermission:
        state = state.copyWith(
          phase: AppUpdatePhase.needsInstallPermission,
          clearErrorMessage: true,
        );
      case ApkInstallLaunchResult.unsupportedPlatform:
        state = state.copyWith(
          phase: AppUpdatePhase.error,
          errorMessage:
              'Direct APK installation is only supported on Android devices.',
        );
      case ApkInstallLaunchResult.failed:
        state = state.copyWith(
          phase: AppUpdatePhase.error,
          errorMessage:
              'Could not launch the Android installer for this update. Try again.',
        );
    }
    return outcome;
  }
}

final appUpdateProvider = NotifierProvider<AppUpdateNotifier, AppUpdateState>(
  AppUpdateNotifier.new,
);
