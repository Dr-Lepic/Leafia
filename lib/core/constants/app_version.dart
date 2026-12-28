/// Application version constants kept in sync with `pubspec.yaml` by CI/CD.
abstract final class AppVersion {
  static const String versionName = '0.1.0-beta.3';
  static const int buildNumber = 3;
  static const String fullVersion = '$versionName+$buildNumber';
}
