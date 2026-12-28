/// Application version constants kept in sync with `pubspec.yaml` by CI/CD.
abstract final class AppVersion {
  static const String versionName = '0.2.0-beta.2';
  static const int buildNumber = 4;
  static const String fullVersion = '$versionName+$buildNumber';
}
