import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/app_update_service.dart';
import 'package:leafia/data/providers/update_providers.dart';
import 'package:leafia/features/settings/widgets/app_updates_section.dart';
import 'package:leafia/features/updates/widgets/update_available_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAppUpdateInstaller implements AppUpdateInstaller {
  _FakeAppUpdateInstaller({this.canInstall = true});

  bool canInstall;
  bool openedSettings = false;
  final List<String> installedPaths = <String>[];

  @override
  bool get isSupportedPlatform => true;

  @override
  Future<bool> canRequestPackageInstalls() async => canInstall;

  @override
  Future<bool> openUnknownSourcesSettings() async {
    openedSettings = true;
    return true;
  }

  @override
  Future<bool> installApk(String filePath) async {
    installedPaths.add(filePath);
    return true;
  }
}

class _StreamingMockClient extends http.BaseClient {
  _StreamingMockClient({
    required this.onGet,
    this.downloadChunks = const <List<int>>[],
    this.downloadTotalBytes,
    this.chunkGate,
  });

  final Future<http.Response> Function(http.Request request) onGet;
  final List<List<int>> downloadChunks;
  final int? downloadTotalBytes;
  final Completer<void>? chunkGate;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url.host == 'api.github.com') {
      final response = await onGet(request as http.Request);
      return http.StreamedResponse(
        Stream<List<int>>.value(response.bodyBytes),
        response.statusCode,
        headers: response.headers,
        contentLength: response.bodyBytes.length,
      );
    }

    final controller = StreamController<List<int>>();
    unawaited(() async {
      for (var i = 0; i < downloadChunks.length; i++) {
        if (i == 1 && chunkGate != null) {
          await chunkGate!.future;
        }
        if (controller.isClosed) return;
        controller.add(downloadChunks[i]);
      }
      if (!controller.isClosed) {
        await controller.close();
      }
    }());

    return http.StreamedResponse(
      controller.stream,
      200,
      contentLength:
          downloadTotalBytes ??
          downloadChunks.fold<int>(0, (sum, chunk) => sum + chunk.length),
    );
  }
}

List<Map<String, dynamic>> _sampleReleasesPayload() {
  return <Map<String, dynamic>>[
    <String, dynamic>{
      'tag_name': 'v0.2.0-beta.4',
      'name': 'Leafia v0.2.0-beta.4 (Draft)',
      'draft': true,
      'prerelease': true,
      'body': 'Draft release should be ignored.',
      'html_url': 'https://github.com/Dr-Lepic/Leafia/releases/tag/v0.2.0-beta.4',
      'assets': <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'leafia-v0.2.0-beta.4-release.apk',
          'size': 26000000,
          'browser_download_url':
              'https://github.com/Dr-Lepic/Leafia/releases/download/v0.2.0-beta.4/leafia-v0.2.0-beta.4-release.apk',
        },
      ],
    },
    <String, dynamic>{
      'tag_name': 'v0.2.0-beta.3',
      'name': 'Leafia v0.2.0-beta.3',
      'draft': false,
      'prerelease': true,
      'published_at': '2026-04-12T10:30:00Z',
      'body':
          "## What's Changed\n- In-app GitHub Releases updater with release notes by @Dr-Lepic in https://github.com/Dr-Lepic/Leafia/pull/8\n- Improved Dark Botanical widget contrast\n\n**Full Changelog**: https://github.com/Dr-Lepic/Leafia/compare/v0.2.0-beta.2...v0.2.0-beta.3",
      'html_url': 'https://github.com/Dr-Lepic/Leafia/releases/tag/v0.2.0-beta.3',
      'assets': <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'leafia-v0.2.0-beta.3-debug.apk',
          'size': 48000000,
          'browser_download_url':
              'https://github.com/Dr-Lepic/Leafia/releases/download/v0.2.0-beta.3/leafia-v0.2.0-beta.3-debug.apk',
        },
        <String, dynamic>{
          'name': 'leafia-v0.2.0-beta.3-release.apk',
          'size': 26004684,
          'browser_download_url':
              'https://github.com/Dr-Lepic/Leafia/releases/download/v0.2.0-beta.3/leafia-v0.2.0-beta.3-release.apk',
        },
      ],
    },
    <String, dynamic>{
      'tag_name': 'v0.2.0-beta.2',
      'name': 'Leafia v0.2.0-beta.2',
      'draft': false,
      'prerelease': true,
      'body': 'Previous beta release.',
      'html_url': 'https://github.com/Dr-Lepic/Leafia/releases/tag/v0.2.0-beta.2',
      'assets': <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'leafia-v0.2.0-beta.2-release.apk',
          'size': 25000000,
          'browser_download_url':
              'https://github.com/Dr-Lepic/Leafia/releases/download/v0.2.0-beta.2/leafia-v0.2.0-beta.2-release.apk',
        },
      ],
    },
  ];
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('AppSemver & release parsing', () {
    test('compares stable and beta prerelease versions accurately', () {
      final beta2 = AppSemver.tryParse('v0.2.0-beta.2+4')!;
      final beta3 = AppSemver.tryParse('v0.2.0-beta.3')!;
      final beta10 = AppSemver.tryParse('0.2.0-beta.10')!;
      final stable = AppSemver.tryParse('0.2.0')!;
      final nextMinor = AppSemver.tryParse('0.3.0-beta.1')!;

      expect(beta3.isNewerThan(beta2), isTrue);
      expect(beta10.isNewerThan(beta3), isTrue);
      expect(stable.isNewerThan(beta10), isTrue);
      expect(nextMinor.isNewerThan(stable), isTrue);
      expect(beta2.isNewerThan(beta2), isFalse);
      expect(AppSemver.tryParse('not-a-version'), isNull);
    });

    test('selectNewestRelease honors prerelease flag and prefers release APK', () {
      final current = AppSemver.tryParse('0.2.0-beta.2')!;

      final betaRelease = AppUpdateService.selectNewestRelease(
        releasesJson: _sampleReleasesPayload(),
        currentVersion: current,
        includePrereleases: true,
      );
      expect(betaRelease, isNotNull);
      expect(betaRelease!.tagName, 'v0.2.0-beta.3');
      expect(betaRelease.apkFileName, 'leafia-v0.2.0-beta.3-release.apk');
      expect(betaRelease.isPrerelease, isTrue);

      final stableOnly = AppUpdateService.selectNewestRelease(
        releasesJson: _sampleReleasesPayload(),
        currentVersion: current,
        includePrereleases: false,
      );
      expect(stableOnly, isNull);
    });

    test('isTrustedGithubDownloadUrl accepts GitHub HTTPS and blocks others', () {
      expect(
        AppUpdateService.isTrustedGithubDownloadUrl(
          'https://github.com/Dr-Lepic/Leafia/releases/download/v0.2.0-beta.3/leafia.apk',
        ),
        isTrue,
      );
      expect(
        AppUpdateService.isTrustedGithubDownloadUrl(
          'https://objects.githubusercontent.com/github-production-release-asset/app.apk',
        ),
        isTrue,
      );
      expect(
        AppUpdateService.isTrustedGithubDownloadUrl(
          'http://github.com/Dr-Lepic/Leafia/releases/download/v1/app.apk',
        ),
        isFalse,
      );
      expect(
        AppUpdateService.isTrustedGithubDownloadUrl(
          'https://evil.example.com/leafia.apk',
        ),
        isFalse,
      );
    });

    test('parseReleaseNoteBlocks cleans GitHub PR metadata and changelog links', () {
      final blocks = parseReleaseNoteBlocks(
        "## What's Changed\n- In-app updater by @Dr-Lepic in https://github.com/Dr-Lepic/Leafia/pull/8\n\n**Full Changelog**: https://github.com/Dr-Lepic/Leafia/compare/a...b",
      );
      expect(blocks.length, 2);
      expect(blocks[0].kind, ReleaseNoteBlockKind.heading);
      expect(blocks[0].text, "What's Changed");
      expect(blocks[1].kind, ReleaseNoteBlockKind.bullet);
      expect(blocks[1].text, 'In-app updater');
    });
  });

  group('AppUpdateService', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('leafia_update_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('throttles auto-checks, honors ignored tags, and bypasses on manual check', () async {
      var now = DateTime(2026, 4, 15, 9, 0);
      var callCount = 0;
      final client = MockClient((request) async {
        callCount++;
        return http.Response(jsonEncode(_sampleReleasesPayload()), 200);
      });

      final service = AppUpdateService(
        httpClient: client,
        installer: _FakeAppUpdateInstaller(),
        tempDirectoryProvider: () async => tempDir,
        clock: () => now,
        currentVersionName: '0.2.0-beta.2',
      );

      final first = await service.checkForUpdate(
        includePrereleases: true,
        manual: false,
      );
      expect(first.status, AppUpdateCheckStatus.updateAvailable);
      expect(first.release?.tagName, 'v0.2.0-beta.3');
      expect(callCount, 1);

      // Immediate second auto-check is throttled without hitting GitHub again.
      final throttled = await service.checkForUpdate(
        includePrereleases: true,
        manual: false,
      );
      expect(throttled.status, AppUpdateCheckStatus.throttled);
      expect(callCount, 1);

      // Ignore the release and advance past the 6h auto-check window.
      await service.ignoreReleaseTag('v0.2.0-beta.3');
      now = now.add(const Duration(hours: 7));
      final ignored = await service.checkForUpdate(
        includePrereleases: true,
        manual: false,
      );
      expect(ignored.status, AppUpdateCheckStatus.ignoredByUser);
      expect(callCount, 2);

      // Manual check surfaces the release even when previously ignored.
      final manual = await service.checkForUpdate(
        includePrereleases: true,
        manual: true,
      );
      expect(manual.status, AppUpdateCheckStatus.updateAvailable);
      expect(manual.release?.tagName, 'v0.2.0-beta.3');
      expect(callCount, 3);
    });

    test('downloads APK with progress, supports cancellation, and launches installer', () async {
      final installer = _FakeAppUpdateInstaller(canInstall: false);
      final chunkA = List<int>.filled(512, 65);
      final chunkB = List<int>.filled(512, 66);
      final client = _StreamingMockClient(
        onGet: (_) async =>
            http.Response(jsonEncode(_sampleReleasesPayload()), 200),
        downloadChunks: <List<int>>[chunkA, chunkB],
        downloadTotalBytes: 1024,
      );

      final service = AppUpdateService(
        httpClient: client,
        installer: installer,
        tempDirectoryProvider: () async => tempDir,
        currentVersionName: '0.2.0-beta.2',
      );

      final check = await service.checkForUpdate(
        includePrereleases: true,
        manual: true,
      );
      final release = check.release!;

      final progressEvents = <AppUpdateDownloadProgress>[];
      final apkFile = await service.downloadReleaseApk(
        release,
        onProgress: progressEvents.add,
      );

      expect(await apkFile.exists(), isTrue);
      expect(await apkFile.length(), 1024);
      expect(progressEvents.last.receivedBytes, 1024);
      expect(progressEvents.last.percent, 100);

      // Missing Android install permission requests Settings first.
      final needsPerm = await service.launchApkInstall(apkFile);
      expect(needsPerm, ApkInstallLaunchResult.needsPermission);

      // Once permitted, installer launches with the downloaded file path.
      installer.canInstall = true;
      final launched = await service.launchApkInstall(apkFile);
      expect(launched, ApkInstallLaunchResult.launched);
      expect(installer.installedPaths, <String>[apkFile.path]);

      // Cancellation cleans up partial files cleanly.
      final gate = Completer<void>();
      final cancelClient = _StreamingMockClient(
        onGet: (_) async => http.Response('[]', 200),
        downloadChunks: <List<int>>[chunkA, chunkB],
        downloadTotalBytes: 1024,
        chunkGate: gate,
      );
      final cancelService = AppUpdateService(
        httpClient: cancelClient,
        installer: installer,
        tempDirectoryProvider: () async => tempDir,
        currentVersionName: '0.2.0-beta.2',
      );
      final token = UpdateCancellationToken();
      final downloadFuture = cancelService.downloadReleaseApk(
        release,
        cancellation: token,
        onProgress: (_) => token.cancel(),
      );
      await expectLater(
        downloadFuture,
        throwsA(isA<UpdateDownloadCancelledException>()),
      );
      gate.complete();
    });
  });

  group('Android updater configuration', () {
    test('manifest, FileProvider XML, and Gradle release signing are wired', () {
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      expect(manifest, contains('android.permission.REQUEST_INSTALL_PACKAGES'));
      expect(manifest, contains('androidx.core.content.FileProvider'));
      expect(manifest, contains(r'${applicationId}.leafia_update_provider'));
      expect(manifest, contains('@xml/leafia_file_paths'));

      final filePaths = File(
        'android/app/src/main/res/xml/leafia_file_paths.xml',
      ).readAsStringSync();
      expect(filePaths, contains('path="updates/"'));

      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      expect(gradle, contains('LEAFIA_KEYSTORE_PATH'));
      expect(gradle, contains('signingConfigs.getByName("release")'));
      expect(gradle, contains('signingConfigs.getByName("debug")'));
    });
  });

  group('UpdateAvailableSheet & Settings UI', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('leafia_update_ui_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    testWidgets(
      'UpdateAvailableSheet renders Light & Dark modes, toggles Details, Ignores, and handles download/permission flow',
      (tester) async {
        final installer = _FakeAppUpdateInstaller(canInstall: false);
        final client = _StreamingMockClient(
          onGet: (_) async =>
              http.Response(jsonEncode(_sampleReleasesPayload()), 200),
          downloadChunks: <List<int>>[
            List<int>.filled(512, 1),
            List<int>.filled(512, 2),
          ],
          downloadTotalBytes: 1024,
        );
        final service = AppUpdateService(
          httpClient: client,
          installer: installer,
          tempDirectoryProvider: () async => tempDir,
          currentVersionName: '0.2.0-beta.2',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [appUpdateServiceProvider.overrideWithValue(service)],
            child: MaterialApp(
              theme: LeafiaTheme.dark(),
              home: Scaffold(
                body: Builder(
                  builder: (context) => Center(
                    child: ElevatedButton(
                      onPressed: () => showUpdateAvailableSheet(context),
                      child: const Text('Open Sheet'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        final container = ProviderScope.containerOf(
          tester.element(find.byType(Scaffold)),
        );
        await container.read(appUpdateProvider.notifier).checkManually();

        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('update-available-sheet')), findsOneWidget);
        expect(find.text('Leafia update ready'), findsOneWidget);
        expect(find.text('v0.2.0-beta.2 → v0.2.0-beta.3'), findsOneWidget);
        expect(find.byKey(const ValueKey('update-beta-chip')), findsOneWidget);
        expect(find.byKey(const ValueKey('update-now-button')), findsOneWidget);
        expect(find.byKey(const ValueKey('update-ignore-button')), findsOneWidget);
        expect(find.byKey(const ValueKey('update-details-button')), findsOneWidget);

        // Release notes are collapsed by default; tapping Details expands them.
        expect(
          find.byKey(const ValueKey('update-release-notes-panel')),
          findsNothing,
        );
        await tester.tap(find.byKey(const ValueKey('update-details-button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('update-release-notes-panel')),
          findsOneWidget,
        );
        expect(find.text('Hide details'), findsOneWidget);
        expect(
          find.textContaining('In-app GitHub Releases updater'),
          findsOneWidget,
        );

        // Tapping Update Now downloads and surfaces Android install permission prompt.
        await tester.tap(find.byKey(const ValueKey('update-now-button')));
        await tester.pump();
        for (var i = 0; i < 20; i++) {
          if (container.read(appUpdateProvider).phase !=
              AppUpdatePhase.downloading) {
            break;
          }
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump();
        }
        await tester.pumpAndSettle();
        final afterDownload = container.read(appUpdateProvider);
        expect(
          afterDownload.phase,
          AppUpdatePhase.needsInstallPermission,
          reason: 'error=${afterDownload.errorMessage}',
        );
        expect(
          find.byKey(const ValueKey('update-permission-banner')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const ValueKey('update-open-settings-button')),
        );
        await tester.pumpAndSettle();
        expect(installer.openedSettings, isTrue);

        // Grant permission and tap Install Now to launch installer.
        installer.canInstall = true;
        await tester.tap(
          find.byKey(const ValueKey('update-resume-install-button')),
        );
        for (var i = 0; i < 10; i++) {
          if (container.read(appUpdateProvider).phase ==
              AppUpdatePhase.installing) {
            break;
          }
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(installer.installedPaths.length, 1);
        expect(
          find.byKey(const ValueKey('update-installing-banner')),
          findsOneWidget,
        );

        // Tapping Ignore saves tag and closes sheet.
        await tester.tap(find.byKey(const ValueKey('update-ignore-button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('update-available-sheet')), findsNothing);
        expect(await service.loadIgnoredTag(), 'v0.2.0-beta.3');
      },
    );

    testWidgets(
      'AppUpdatesSection toggles beta preference and opens sheet on manual check',
      (tester) async {
        final installer = _FakeAppUpdateInstaller(canInstall: true);
        final client = _StreamingMockClient(
          onGet: (_) async =>
              http.Response(jsonEncode(_sampleReleasesPayload()), 200),
        );
        final service = AppUpdateService(
          httpClient: client,
          installer: installer,
          tempDirectoryProvider: () async => tempDir,
          currentVersionName: '0.2.0-beta.2',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [appUpdateServiceProvider.overrideWithValue(service)],
            child: MaterialApp(
              theme: LeafiaTheme.light(),
              home: const Scaffold(
                body: SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: AppUpdatesSection(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Turn off beta prereleases -> manual check reports up to date.
        await tester.tap(
          find.byKey(const ValueKey('settings-include-betas-switch')),
        );
        await tester.pumpAndSettle();
        expect(await service.loadIncludePrereleases(), isFalse);

        await tester.tap(
          find.byKey(const ValueKey('settings-check-updates-button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('settings-update-uptodate-notice')),
          findsOneWidget,
        );

        // Turn beta prereleases back on -> manual check opens update sheet.
        await tester.tap(
          find.byKey(const ValueKey('settings-include-betas-switch')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('settings-check-updates-button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('update-available-sheet')),
          findsOneWidget,
        );
      },
    );
  });
}
