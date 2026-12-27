import 'package:flutter_test/flutter_test.dart';

import '../scripts/bump_version.dart';

void main() {
  group('bumpVersion', () {
    test('increments pre-release beta number and Android build number', () {
      final next = bumpVersion('0.1.0-beta.1', 1);
      expect(next.versionName, '0.1.0-beta.2');
      expect(next.buildNumber, 2);
    });

    test('increments pre-release rc number and build number', () {
      final next = bumpVersion('1.0.0-rc.2', 9);
      expect(next.versionName, '1.0.0-rc.3');
      expect(next.buildNumber, 10);
    });

    test('adds .1 suffix for bare pre-release label', () {
      final next = bumpVersion('0.1.0-alpha', 3);
      expect(next.versionName, '0.1.0-alpha.1');
      expect(next.buildNumber, 4);
    });

    test('increments patch version and build number for stable releases', () {
      final next = bumpVersion('1.0.0', 5);
      expect(next.versionName, '1.0.1');
      expect(next.buildNumber, 6);
    });
  });
}
