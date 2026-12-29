import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/plant_encyclopedia.dart';
import 'package:leafia/features/explore/species_detail_screen.dart';
import 'package:leafia/features/plant_passport/plant_passport_screen.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Bundled species reference photos', () {
    test(
      'every encyclopedia species has a valid bundled WebP asset and attribution entry',
      () {
        final creditsFile = File('assets/plants/CREDITS.md');
        expect(creditsFile.existsSync(), isTrue);
        final creditsText = creditsFile.readAsStringSync();

        var totalBytes = 0;
        for (final entry in PlantEncyclopedia.all) {
          final assetFile = File(entry.referencePhotoAsset);
          expect(
            assetFile.existsSync(),
            isTrue,
            reason: 'Missing bundled photo for ${entry.speciesKey}',
          );
          final bytes = assetFile.readAsBytesSync();
          expect(
            bytes.length,
            greaterThan(2048),
            reason: 'Photo too small for ${entry.speciesKey}',
          );
          // Verify RIFF....WEBP container magic header.
          expect(
            String.fromCharCodes(bytes.sublist(0, 4)),
            'RIFF',
            reason: 'Invalid RIFF header for ${entry.speciesKey}',
          );
          expect(
            String.fromCharCodes(bytes.sublist(8, 12)),
            'WEBP',
            reason: 'Invalid WEBP header for ${entry.speciesKey}',
          );
          expect(
            creditsText,
            contains('`${entry.speciesKey}.webp`'),
            reason: 'Missing credit entry for ${entry.speciesKey}',
          );
          totalBytes += bytes.length;
        }

        // Keep total bundled species photos lean for offline APK distribution.
        expect(totalBytes, lessThan(12 * 1024 * 1024));
      },
    );

    test('PlantEncyclopedia.referencePhotoFor resolves demo & common species', () {
      expect(
        PlantEncyclopedia.referencePhotoFor(
          speciesName: 'Swiss Cheese Vine',
          commonName: 'Monstera Adansonii',
        ),
        'assets/plants/monstera_adansonii.webp',
      );
      expect(
        PlantEncyclopedia.referencePhotoFor(
          speciesName: 'Spathiphyllum wallisii',
          commonName: 'Peace Lily',
        ),
        'assets/plants/peace_lily.webp',
      );
      expect(
        PlantEncyclopedia.referencePhotoFor(
          speciesName: 'Epipremnum aureum',
          commonName: 'Golden Pothos',
        ),
        'assets/plants/golden_pothos.webp',
      );
      expect(
        PlantEncyclopedia.referencePhotoFor(
          speciesName: 'Unknown Alien Fern',
          commonName: 'Mystery Sprout',
        ),
        isNull,
      );
    });

    testWidgets(
      'PlantPhotoBox uses bundled species reference photo when no user photo is set, and prefers user File when present',
      (tester) async {
        final tempDir = Directory.systemTemp.createTempSync(
          'leafia_photo_priority_',
        );
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });
        final userPhoto = File('${tempDir.path}/my_monstera.webp');
        userPhoto.writeAsBytesSync(
          File('assets/plants/monstera_deliciosa.webp').readAsBytesSync(),
        );

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: LeafiaTheme.light(),
              home: const Scaffold(
                body: SizedBox(
                  width: 120,
                  height: 120,
                  child: PlantPhotoBox(
                    photoPath: null,
                    fallbackAssetPath: 'assets/plants/monstera_adansonii.webp',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final assetImage = tester.widget<Image>(find.byType(Image));
        expect(assetImage.image, isA<ResizeImage>());
        expect(
          ((assetImage.image as ResizeImage).imageProvider as AssetImage)
              .assetName,
          'assets/plants/monstera_adansonii.webp',
        );

        // Now supply a user-captured cover photo -> FileImage takes priority.
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: LeafiaTheme.light(),
              home: Scaffold(
                body: SizedBox(
                  width: 120,
                  height: 120,
                  child: PlantPhotoBox(
                    photoPath: userPhoto.path,
                    fallbackAssetPath: 'assets/plants/monstera_adansonii.webp',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();

        final fileImage = tester.widget<Image>(find.byType(Image));
        expect(fileImage.image, isA<ResizeImage>());
        expect(
          (fileImage.image as ResizeImage).imageProvider,
          isA<FileImage>(),
        );
      },
    );

    testWidgets(
      'SpeciesDetailScreen and PlantPassportScreen render bundled reference photo and badge',
      (tester) async {
        final db = AppDatabase(
          DatabaseConnection(
            NativeDatabase.memory(),
            closeStreamsSynchronously: true,
          ),
        );
        try {
          late int plantId;
          await tester.runAsync(() async {
            final spaceId = await db.spacesDao.createSpace(
              SpacesCompanion.insert(
                name: 'Veranda',
                lightLevel: LightLevel.brightIndirect,
              ),
            );
            plantId = await db.plantsDao.createPlant(
              PlantsCompanion.insert(
                spaceId: spaceId,
                nickname: 'Peace Lily',
                speciesName: 'Spathiphyllum wallisii',
                potMaterial: PotMaterial.ceramic,
                wateringMethod: WateringMethod.topWater,
              ),
            );
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [appDatabaseProvider.overrideWithValue(db)],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: const SpeciesDetailScreen(speciesKey: 'peace_lily'),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 150));

          expect(
            find.byKey(const ValueKey('species-detail-photo')),
            findsOneWidget,
          );
          expect(find.text('Reference photo'), findsOneWidget);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [appDatabaseProvider.overrideWithValue(db)],
              child: MaterialApp(
                theme: LeafiaTheme.dark(),
                home: PlantPassportScreen(plantId: plantId),
              ),
            ),
          );
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 80)),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 150));

          expect(
            find.byKey(const ValueKey('passport-reference-photo-badge')),
            findsOneWidget,
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await tester.runAsync(() => db.close());
        }
      },
    );
  });
}
