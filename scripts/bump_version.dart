import 'dart:io';

/// Updates `pubspec.yaml` and `lib/core/constants/app_version.dart` using
/// Leafia's SemVer + Android build-number scheme:
/// - Pre-release: `X.Y.Z-<label>.N+B` -> `X.Y.Z-<label>.(N+1)+(B+1)`
/// - Stable:      `X.Y.Z+B`           -> `X.Y.(Z+1)+(B+1)`
///
/// Usage:
///   dart run scripts/bump_version.dart --bump [--github-output <path>]
///   dart run scripts/bump_version.dart --sync-only [--github-output <path>]
void main(List<String> args) {
  final shouldBump = args.contains('--bump');
  final syncOnly = args.contains('--sync-only');
  if (shouldBump == syncOnly) {
    stderr.writeln(
      'Usage: dart run scripts/bump_version.dart (--bump | --sync-only) '
      '[--github-output <path>]',
    );
    exitCode = 64;
    return;
  }

  String? githubOutputPath;
  final outputFlagIndex = args.indexOf('--github-output');
  if (outputFlagIndex != -1 && outputFlagIndex + 1 < args.length) {
    githubOutputPath = args[outputFlagIndex + 1];
  }

  final pubspecFile = File('pubspec.yaml');
  if (!pubspecFile.existsSync()) {
    stderr.writeln('Error: pubspec.yaml not found in ${Directory.current.path}');
    exitCode = 1;
    return;
  }

  final pubspecContent = pubspecFile.readAsStringSync();
  final versionLineRegex = RegExp(
    r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+(?:-[a-zA-Z0-9.-]+)?)\+([0-9]+)\s*$',
    multiLine: true,
  );
  final match = versionLineRegex.firstMatch(pubspecContent);
  if (match == null) {
    stderr.writeln(
      'Error: Could not parse `version: <name>+<build>` in pubspec.yaml',
    );
    exitCode = 1;
    return;
  }

  var versionName = match.group(1)!;
  var buildNumber = int.parse(match.group(2)!);

  if (shouldBump) {
    final bumped = bumpVersion(versionName, buildNumber);
    versionName = bumped.versionName;
    buildNumber = bumped.buildNumber;

    final updatedPubspec = pubspecContent.replaceFirst(
      versionLineRegex,
      'version: $versionName+$buildNumber',
    );
    pubspecFile.writeAsStringSync(updatedPubspec);
  }

  final appVersionFile = File('lib/core/constants/app_version.dart');
  appVersionFile.parent.createSync(recursive: true);
  appVersionFile.writeAsStringSync('''
/// Application version constants kept in sync with `pubspec.yaml` by CI/CD.
abstract final class AppVersion {
  static const String versionName = '$versionName';
  static const int buildNumber = $buildNumber;
  static const String fullVersion = '\$versionName+\$buildNumber';
}
''');

  final isPrerelease = versionName.contains('-');
  final fullVersion = '$versionName+$buildNumber';
  stdout.writeln('version_name=$versionName');
  stdout.writeln('build_number=$buildNumber');
  stdout.writeln('full_version=$fullVersion');
  stdout.writeln('is_prerelease=$isPrerelease');

  if (githubOutputPath != null) {
    File(githubOutputPath).writeAsStringSync(
      'version_name=$versionName\n'
      'build_number=$buildNumber\n'
      'full_version=$fullVersion\n'
      'is_prerelease=$isPrerelease\n',
      mode: FileMode.append,
    );
  }
}

/// Computes the next version name and strictly incremented Android build number.
({String versionName, int buildNumber}) bumpVersion(
  String currentName,
  int currentBuild,
) {
  final nextBuild = currentBuild + 1;

  // Pre-release with trailing numeric identifier, e.g. `0.1.0-beta.1` or `1.0.0-rc.2`.
  final preNumeric = RegExp(r'^([0-9]+\.[0-9]+\.[0-9]+-[a-zA-Z0-9-]+)\.([0-9]+)$');
  final preMatch = preNumeric.firstMatch(currentName);
  if (preMatch != null) {
    final prefix = preMatch.group(1)!;
    final nextPre = int.parse(preMatch.group(2)!) + 1;
    return (versionName: '$prefix.$nextPre', buildNumber: nextBuild);
  }

  // Pre-release without trailing number, e.g. `0.1.0-beta` -> `0.1.0-beta.1`.
  if (currentName.contains('-')) {
    return (versionName: '$currentName.1', buildNumber: nextBuild);
  }

  // Stable SemVer `MAJOR.MINOR.PATCH` -> `MAJOR.MINOR.(PATCH+1)`.
  final parts = currentName.split('.');
  final major = int.parse(parts[0]);
  final minor = int.parse(parts[1]);
  final patch = int.parse(parts[2]) + 1;
  return (versionName: '$major.$minor.$patch', buildNumber: nextBuild);
}
