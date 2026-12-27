import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:leafia/core/services/weather_daylight_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const dhaka = WeatherLocation(
    cityName: 'Dhaka',
    country: 'Bangladesh',
    latitude: 23.8103,
    longitude: 90.4125,
  );

  const london = WeatherLocation(
    cityName: 'London',
    country: 'United Kingdom',
    latitude: 51.5072,
    longitude: -0.1276,
  );

  const sydney = WeatherLocation(
    cityName: 'Sydney',
    country: 'Australia',
    latitude: -33.8688,
    longitude: 151.2093,
  );

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('WeatherLocation & CachedWeatherSnapshot models', () {
    test('presetLocations provides 8 diverse global cities', () {
      expect(WeatherLocation.presetLocations.length, 8);
      final names = WeatherLocation.presetLocations
          .map((loc) => loc.cityName)
          .toSet();
      expect(
        names,
        containsAll(<String>[
          'Dhaka',
          'London',
          'New York',
          'Tokyo',
          'Sydney',
          'Singapore',
          'San Francisco',
          'Berlin',
        ]),
      );
      for (final loc in WeatherLocation.presetLocations) {
        expect(loc.latitude, inInclusiveRange(-90.0, 90.0));
        expect(loc.longitude, inInclusiveRange(-180.0, 180.0));
        expect(loc.displayLabel, contains(loc.cityName));
      }
    });

    test('WeatherLocation supports JSON round-trip and value equality', () {
      final decoded = WeatherLocation.fromJson(dhaka.toJson());
      expect(decoded, dhaka);
      expect(decoded.hashCode, dhaka.hashCode);
      expect(decoded.displayLabel, 'Dhaka, Bangladesh');

      const cityOnly = WeatherLocation(
        cityName: 'Testville',
        latitude: 10.0,
        longitude: 20.0,
      );
      expect(cityOnly.displayLabel, 'Testville');
      expect(WeatherLocation.fromJson(cityOnly.toJson()), cityOnly);
    });

    test('CachedWeatherSnapshot supports JSON round-trip and isFresh TTL', () {
      final fetchedAt = DateTime(2025, 6, 21, 9, 0);
      final snapshot = CachedWeatherSnapshot(
        temperatureC: 30,
        humidityPercent: 72,
        sunrise: DateTime(2025, 6, 21, 5, 12),
        sunset: DateTime(2025, 6, 21, 18, 49),
        fetchedAt: fetchedAt,
        location: dhaka,
        isOfflineFallback: false,
      );

      final roundTripped = CachedWeatherSnapshot.fromJson(snapshot.toJson());
      expect(roundTripped, snapshot);
      expect(roundTripped.hashCode, snapshot.hashCode);

      expect(snapshot.isFresh(DateTime(2025, 6, 21, 9, 0)), isTrue);
      expect(snapshot.isFresh(DateTime(2025, 6, 21, 11, 59)), isTrue);
      expect(snapshot.isFresh(DateTime(2025, 6, 21, 12, 0)), isFalse);
      expect(snapshot.isFresh(DateTime(2025, 6, 21, 8, 59)), isFalse);
    });
  });

  group('SolarDaylightCalculator', () {
    test('defaultDaylight returns 06:00 to 18:00 on requested date', () {
      final localDate = DateTime(2025, 4, 15, 14, 30);
      final localDaylight = SolarDaylightCalculator.defaultDaylight(localDate);
      expect(localDaylight.sunrise, DateTime(2025, 4, 15, 6, 0));
      expect(localDaylight.sunset, DateTime(2025, 4, 15, 18, 0));

      final utcDate = DateTime.utc(2025, 4, 15, 14, 30);
      final utcDaylight = SolarDaylightCalculator.defaultDaylight(utcDate);
      expect(utcDaylight.sunrise, DateTime.utc(2025, 4, 15, 6, 0));
      expect(utcDaylight.sunset, DateTime.utc(2025, 4, 15, 18, 0));
    });

    test('computes realistic summer vs winter daylight for Dhaka (UTC+6)', () {
      final summer = SolarDaylightCalculator.calculate(
        date: DateTime(2025, 6, 21),
        latitude: dhaka.latitude,
        longitude: dhaka.longitude,
        timeZoneOffset: const Duration(hours: 6),
      );
      final winter = SolarDaylightCalculator.calculate(
        date: DateTime(2025, 12, 21),
        latitude: dhaka.latitude,
        longitude: dhaka.longitude,
        timeZoneOffset: const Duration(hours: 6),
      );

      // Dhaka June solstice: sunrise ~05:12, sunset ~18:49 (~13h37m daylight)
      expect(summer.sunrise.hour, 5);
      expect(summer.sunrise.minute, inInclusiveRange(5, 20));
      expect(summer.sunset.hour, 18);
      expect(summer.sunset.minute, inInclusiveRange(40, 58));

      // Dhaka December solstice: sunrise ~06:38, sunset ~17:17 (~10h39m daylight)
      expect(winter.sunrise.hour, 6);
      expect(winter.sunrise.minute, inInclusiveRange(30, 48));
      expect(winter.sunset.hour, 17);
      expect(winter.sunset.minute, inInclusiveRange(10, 28));

      expect(
        summer.sunset.difference(summer.sunrise),
        greaterThan(winter.sunset.difference(winter.sunrise)),
      );
    });

    test('computes realistic summer vs winter daylight for London', () {
      final summerBst = SolarDaylightCalculator.calculate(
        date: DateTime(2025, 6, 21),
        latitude: london.latitude,
        longitude: london.longitude,
        timeZoneOffset: const Duration(hours: 1),
      );
      final winterGmt = SolarDaylightCalculator.calculate(
        date: DateTime(2025, 12, 21),
        latitude: london.latitude,
        longitude: london.longitude,
        timeZoneOffset: Duration.zero,
      );

      // London June (BST): sunrise ~04:43, sunset ~21:21 (>16h daylight)
      expect(summerBst.sunrise.hour, 4);
      expect(summerBst.sunrise.minute, inInclusiveRange(35, 55));
      expect(summerBst.sunset.hour, 21);
      expect(summerBst.sunset.minute, inInclusiveRange(10, 30));

      // London December (GMT): sunrise ~08:04, sunset ~15:54 (<8h daylight)
      expect(winterGmt.sunrise.hour, 8);
      expect(winterGmt.sunrise.minute, inInclusiveRange(0, 15));
      expect(winterGmt.sunset.hour, 15);
      expect(winterGmt.sunset.minute, inInclusiveRange(45, 59));

      expect(
        summerBst.sunset.difference(summerBst.sunrise).inHours,
        greaterThanOrEqualTo(16),
      );
      expect(
        winterGmt.sunset.difference(winterGmt.sunrise).inHours,
        lessThanOrEqualTo(8),
      );
    });

    test('computes Southern Hemisphere inversion for Sydney', () {
      // Southern Hemisphere summer is December (AEDT UTC+11), winter is June (AEST UTC+10)
      final southernSummer = SolarDaylightCalculator.calculate(
        date: DateTime(2025, 12, 21),
        latitude: sydney.latitude,
        longitude: sydney.longitude,
        timeZoneOffset: const Duration(hours: 11),
      );
      final southernWinter = SolarDaylightCalculator.calculate(
        date: DateTime(2025, 6, 21),
        latitude: sydney.latitude,
        longitude: sydney.longitude,
        timeZoneOffset: const Duration(hours: 10),
      );

      final summerDuration = southernSummer.sunset.difference(
        southernSummer.sunrise,
      );
      final winterDuration = southernWinter.sunset.difference(
        southernWinter.sunrise,
      );

      expect(summerDuration.inHours, greaterThanOrEqualTo(14));
      expect(winterDuration.inHours, inInclusiveRange(9, 10));
      expect(summerDuration, greaterThan(winterDuration));
    });

    test('clamps extreme polar cases and invalid coordinates to 06:00-18:00', () {
      final juneDate = DateTime(2025, 6, 21);
      final decDate = DateTime(2025, 12, 21);

      // Svalbard (78.22° N): midnight sun in June, polar night in December
      final midnightSun = SolarDaylightCalculator.calculate(
        date: juneDate,
        latitude: 78.2232,
        longitude: 15.6267,
        timeZoneOffset: const Duration(hours: 2),
      );
      final polarNight = SolarDaylightCalculator.calculate(
        date: decDate,
        latitude: 78.2232,
        longitude: 15.6267,
        timeZoneOffset: const Duration(hours: 1),
      );
      final northPole = SolarDaylightCalculator.calculate(
        date: juneDate,
        latitude: 90.0,
        longitude: 0.0,
      );
      final southPole = SolarDaylightCalculator.calculate(
        date: decDate,
        latitude: -90.0,
        longitude: 0.0,
      );
      final nanCoords = SolarDaylightCalculator.calculate(
        date: juneDate,
        latitude: double.nan,
        longitude: double.infinity,
      );

      for (final result in [
        midnightSun,
        northPole,
        nanCoords,
      ]) {
        expect(result.sunrise, DateTime(2025, 6, 21, 6, 0));
        expect(result.sunset, DateTime(2025, 6, 21, 18, 0));
        expect(result.sunset.isAfter(result.sunrise), isTrue);
      }

      for (final result in [polarNight, southPole]) {
        expect(result.sunrise, DateTime(2025, 12, 21, 6, 0));
        expect(result.sunset, DateTime(2025, 12, 21, 18, 0));
        expect(result.sunset.isAfter(result.sunrise), isTrue);
      }
    });
  });

  group('WeatherDaylightService forecast & caching', () {
    test(
      'returns default 22°C / 64% (06:00-18:00) offline fallback when no location is saved',
      () async {
        var httpCalls = 0;
        final client = MockClient((request) async {
          httpCalls++;
          return http.Response('{}', 200);
        });
        final now = DateTime(2025, 6, 21, 10, 15);
        final service = WeatherDaylightService(
          httpClient: client,
          clock: () => now,
        );

        final snapshot = await service.getWeatherForToday();

        expect(httpCalls, 0);
        expect(snapshot.temperatureC, 22);
        expect(snapshot.humidityPercent, 64);
        expect(snapshot.sunrise, DateTime(2025, 6, 21, 6, 0));
        expect(snapshot.sunset, DateTime(2025, 6, 21, 18, 0));
        expect(snapshot.location, isNull);
        expect(snapshot.isOfflineFallback, isTrue);
      },
    );

    test(
      'fetches Open-Meteo forecast, caches it, and reuses cache within TTL without extra HTTP calls',
      () async {
        var httpCalls = 0;
        Uri? capturedUri;
        final client = MockClient((request) async {
          httpCalls++;
          capturedUri = request.url;
          return http.Response(
            jsonEncode(<String, dynamic>{
              'current': <String, dynamic>{
                'temperature_2m': 29.6,
                'relative_humidity_2m': 74.2,
              },
              'daily': <String, dynamic>{
                'sunrise': <String>['2025-06-21T05:11'],
                'sunset': <String>['2025-06-21T18:49'],
              },
            }),
            200,
          );
        });

        var fakeNow = DateTime(2025, 6, 21, 9, 0);
        final service = WeatherDaylightService(
          httpClient: client,
          clock: () => fakeNow,
        );

        await service.saveLocation(dhaka);
        expect(await service.loadSavedLocation(), dhaka);

        // First call hits Open-Meteo
        final first = await service.getWeatherForToday();
        expect(httpCalls, 1);
        expect(capturedUri?.host, 'api.open-meteo.com');
        expect(capturedUri?.path, '/v1/forecast');
        expect(capturedUri?.queryParameters['latitude'], '23.8103');
        expect(capturedUri?.queryParameters['longitude'], '90.4125');
        expect(
          capturedUri?.queryParameters['current'],
          'temperature_2m,relative_humidity_2m',
        );
        expect(capturedUri?.queryParameters['daily'], 'sunrise,sunset');
        expect(capturedUri?.queryParameters['timezone'], 'auto');
        expect(capturedUri?.queryParameters['forecast_days'], '1');

        expect(first.temperatureC, 30);
        expect(first.humidityPercent, 74);
        expect(first.sunrise, DateTime(2025, 6, 21, 5, 11));
        expect(first.sunset, DateTime(2025, 6, 21, 18, 49));
        expect(first.location, dhaka);
        expect(first.isOfflineFallback, isFalse);

        // Verify persisted in SharedPreferences
        final cached = await service.loadCachedWeather();
        expect(cached, first);

        // 2 hours later (within 3h TTL) -> cache hit, NO HTTP call
        fakeNow = DateTime(2025, 6, 21, 11, 0);
        final second = await service.getWeatherForToday();
        expect(httpCalls, 1);
        expect(second, first);

        // forceRefresh bypasses cache
        final forced = await service.getWeatherForToday(forceRefresh: true);
        expect(httpCalls, 2);
        expect(forced.fetchedAt, fakeNow);

        // 4 hours after forced refresh (beyond 3h TTL) -> fetches again
        fakeNow = DateTime(2025, 6, 21, 15, 1);
        final refreshed = await service.getWeatherForToday();
        expect(httpCalls, 3);
        expect(refreshed.fetchedAt, fakeNow);
      },
    );

    test(
      're-anchors sunrise and sunset when calendar date rolls over within cache TTL',
      () async {
        var httpCalls = 0;
        final client = MockClient((request) async {
          httpCalls++;
          return http.Response(
            jsonEncode(<String, dynamic>{
              'current': <String, dynamic>{
                'temperature_2m': 27.0,
                'relative_humidity_2m': 80.0,
              },
              'daily': <String, dynamic>{
                'sunrise': <String>['2025-06-21T05:11'],
                'sunset': <String>['2025-06-21T18:49'],
              },
            }),
            200,
          );
        });

        final lateNight = DateTime(2025, 6, 21, 23, 0);
        final nextMorning = DateTime(2025, 6, 22, 0, 30);
        final service = WeatherDaylightService(httpClient: client);
        await service.saveLocation(dhaka);

        await service.getWeatherForToday(now: lateNight);
        expect(httpCalls, 1);

        final rolledOver = await service.getWeatherForToday(now: nextMorning);
        expect(httpCalls, 1);
        expect(rolledOver.temperatureC, 27);
        expect(rolledOver.humidityPercent, 80);
        expect(rolledOver.isOfflineFallback, isFalse);

        final expectedDaylight = SolarDaylightCalculator.calculate(
          date: nextMorning,
          latitude: dhaka.latitude,
          longitude: dhaka.longitude,
        );
        expect(rolledOver.sunrise, expectedDaylight.sunrise);
        expect(rolledOver.sunset, expectedDaylight.sunset);
      },
    );

    test(
      'uses astronomical daylight when Open-Meteo response omits daily sunrise/sunset',
      () async {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'current': <String, dynamic>{
                'temperature_2m': 19.2,
                'relative_humidity_2m': 60.8,
              },
            }),
            200,
          );
        });

        final now = DateTime(2025, 6, 21, 10, 0);
        final service = WeatherDaylightService(
          httpClient: client,
          clock: () => now,
        );
        await service.saveLocation(london);

        final snapshot = await service.getWeatherForToday();
        final expectedDaylight = SolarDaylightCalculator.calculate(
          date: now,
          latitude: london.latitude,
          longitude: london.longitude,
        );

        expect(snapshot.temperatureC, 19);
        expect(snapshot.humidityPercent, 61);
        expect(snapshot.sunrise, expectedDaylight.sunrise);
        expect(snapshot.sunset, expectedDaylight.sunset);
        expect(snapshot.isOfflineFallback, isFalse);
      },
    );
  });

  group('WeatherDaylightService offline & error resilience', () {
    test(
      'falls back to 22°C / 64% + astronomical daylight on SocketException when no cache exists',
      () async {
        final client = MockClient((request) async {
          throw const SocketException('No internet');
        });
        final now = DateTime(2025, 6, 21, 10, 0);
        final service = WeatherDaylightService(
          httpClient: client,
          clock: () => now,
        );
        await service.saveLocation(dhaka);

        final snapshot = await service.getWeatherForToday();
        final expectedDaylight = SolarDaylightCalculator.calculate(
          date: now,
          latitude: dhaka.latitude,
          longitude: dhaka.longitude,
        );

        expect(snapshot.temperatureC, 22);
        expect(snapshot.humidityPercent, 64);
        expect(snapshot.sunrise, expectedDaylight.sunrise);
        expect(snapshot.sunset, expectedDaylight.sunset);
        expect(snapshot.location, dhaka);
        expect(snapshot.isOfflineFallback, isTrue);
      },
    );

    test(
      'falls back to stale cached temp/humidity + freshly calculated astronomical daylight on HTTP 500',
      () async {
        var shouldFail = false;
        final client = MockClient((request) async {
          if (shouldFail) {
            return http.Response('Internal Server Error', 500);
          }
          return http.Response(
            jsonEncode(<String, dynamic>{
              'current': <String, dynamic>{
                'temperature_2m': 31.4,
                'relative_humidity_2m': 78.6,
              },
              'daily': <String, dynamic>{
                'sunrise': <String>['2025-06-21T05:11'],
                'sunset': <String>['2025-06-21T18:49'],
              },
            }),
            200,
          );
        });

        final service = WeatherDaylightService(httpClient: client);
        await service.saveLocation(dhaka);

        final day1 = DateTime(2025, 6, 21, 9, 0);
        final fresh = await service.getWeatherForToday(now: day1);
        expect(fresh.temperatureC, 31);
        expect(fresh.humidityPercent, 79);
        expect(fresh.isOfflineFallback, isFalse);

        // Next day, API fails with HTTP 500
        shouldFail = true;
        final day2 = DateTime(2025, 6, 22, 10, 0);
        final fallback = await service.getWeatherForToday(now: day2);
        final expectedDay2Daylight = SolarDaylightCalculator.calculate(
          date: day2,
          latitude: dhaka.latitude,
          longitude: dhaka.longitude,
        );

        expect(fallback.temperatureC, 31);
        expect(fallback.humidityPercent, 79);
        expect(fallback.sunrise, expectedDay2Daylight.sunrise);
        expect(fallback.sunset, expectedDay2Daylight.sunset);
        expect(fallback.fetchedAt, day1);
        expect(fallback.location, dhaka);
        expect(fallback.isOfflineFallback, isTrue);
      },
    );

    test(
      'handles malformed JSON and TimeoutException without throwing',
      () async {
        final malformedClient = MockClient(
          (request) async => http.Response('{bad json', 200),
        );
        final now = DateTime(2025, 6, 21, 10, 0);
        final service1 = WeatherDaylightService(
          httpClient: malformedClient,
          clock: () => now,
        );
        await service1.saveLocation(dhaka);

        final fallback1 = await service1.getWeatherForToday();
        expect(fallback1.temperatureC, 22);
        expect(fallback1.humidityPercent, 64);
        expect(fallback1.isOfflineFallback, isTrue);

        final timeoutClient = MockClient((request) async {
          throw TimeoutException('Timed out');
        });
        final service2 = WeatherDaylightService(
          httpClient: timeoutClient,
          clock: () => now,
        );
        final fallback2 = await service2.getWeatherForToday();
        expect(fallback2.temperatureC, 22);
        expect(fallback2.humidityPercent, 64);
        expect(fallback2.isOfflineFallback, isTrue);
      },
    );

    test(
      'handles corrupted SharedPreferences values safely without throwing',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          WeatherDaylightService.locationPrefsKey: '{corrupt',
          WeatherDaylightService.cachePrefsKey: 'not-json',
        });

        final service = WeatherDaylightService(
          httpClient: MockClient((_) async => http.Response('{}', 500)),
          clock: () => DateTime(2025, 6, 21, 10, 0),
        );

        expect(await service.loadSavedLocation(), isNull);
        expect(await service.loadCachedWeather(), isNull);

        final snapshot = await service.getWeatherForToday();
        expect(snapshot.temperatureC, 22);
        expect(snapshot.humidityPercent, 64);
        expect(snapshot.sunrise, DateTime(2025, 6, 21, 6, 0));
        expect(snapshot.sunset, DateTime(2025, 6, 21, 18, 0));
        expect(snapshot.isOfflineFallback, isTrue);
      },
    );
  });

  group('WeatherDaylightService location clearing & switching', () {
    test(
      'clearing location resets cleanly to default 06:00-18:00 offline fallback',
      () async {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'current': <String, dynamic>{
                'temperature_2m': 33.0,
                'relative_humidity_2m': 81.0,
              },
              'daily': <String, dynamic>{
                'sunrise': <String>['2025-06-21T05:11'],
                'sunset': <String>['2025-06-21T18:49'],
              },
            }),
            200,
          );
        });
        final now = DateTime(2025, 6, 21, 10, 0);
        final service = WeatherDaylightService(
          httpClient: client,
          clock: () => now,
        );

        await service.saveLocation(dhaka);
        final fetched = await service.getWeatherForToday();
        expect(fetched.isOfflineFallback, isFalse);
        expect(await service.loadCachedWeather(), isNotNull);

        // Clear saved location
        await service.saveLocation(null);
        expect(await service.loadSavedLocation(), isNull);
        expect(await service.loadCachedWeather(), isNull);

        final resetSnapshot = await service.getWeatherForToday();
        expect(resetSnapshot.temperatureC, 22);
        expect(resetSnapshot.humidityPercent, 64);
        expect(resetSnapshot.sunrise, DateTime(2025, 6, 21, 6, 0));
        expect(resetSnapshot.sunset, DateTime(2025, 6, 21, 18, 0));
        expect(resetSnapshot.location, isNull);
        expect(resetSnapshot.isOfflineFallback, isTrue);
      },
    );

    test('switching to a new city clears previous city cache', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'current': <String, dynamic>{
              'temperature_2m': 28.0,
              'relative_humidity_2m': 70.0,
            },
            'daily': <String, dynamic>{
              'sunrise': <String>['2025-06-21T05:11'],
              'sunset': <String>['2025-06-21T18:49'],
            },
          }),
          200,
        );
      });
      final service = WeatherDaylightService(
        httpClient: client,
        clock: () => DateTime(2025, 6, 21, 10, 0),
      );

      await service.saveLocation(dhaka);
      await service.getWeatherForToday();
      expect(await service.loadCachedWeather(), isNotNull);

      await service.saveLocation(london);
      expect(await service.loadSavedLocation(), london);
      expect(await service.loadCachedWeather(), isNull);
    });
  });

  group('WeatherDaylightService.searchCities', () {
    test('returns presetLocations without HTTP call when query is empty', () async {
      var httpCalls = 0;
      final service = WeatherDaylightService(
        httpClient: MockClient((_) async {
          httpCalls++;
          return http.Response('{}', 200);
        }),
      );

      expect(await service.searchCities(''), WeatherLocation.presetLocations);
      expect(
        await service.searchCities('   '),
        WeatherLocation.presetLocations,
      );
      expect(httpCalls, 0);
    });

    test('parses Open-Meteo geocoding results cleanly', () async {
      Uri? capturedUri;
      final service = WeatherDaylightService(
        httpClient: MockClient((request) async {
          capturedUri = request.url;
          return http.Response(
            jsonEncode(<String, dynamic>{
              'results': <Map<String, dynamic>>[
                <String, dynamic>{
                  'name': 'Chattogram',
                  'country': 'Bangladesh',
                  'latitude': 22.3569,
                  'longitude': 91.7832,
                },
                <String, dynamic>{
                  'name': 'Kyoto',
                  'country_code': 'JP',
                  'latitude': 35.0116,
                  'longitude': 135.7681,
                },
                <String, dynamic>{
                  'name': '',
                  'latitude': 0.0,
                  'longitude': 0.0,
                },
              ],
            }),
            200,
          );
        }),
      );

      final results = await service.searchCities('  Chattogram ');
      expect(capturedUri?.host, 'geocoding-api.open-meteo.com');
      expect(capturedUri?.path, '/v1/search');
      expect(capturedUri?.queryParameters['name'], 'Chattogram');
      expect(capturedUri?.queryParameters['count'], '6');
      expect(capturedUri?.queryParameters['language'], 'en');
      expect(capturedUri?.queryParameters['format'], 'json');

      expect(results.length, 2);
      expect(
        results.first,
        const WeatherLocation(
          cityName: 'Chattogram',
          country: 'Bangladesh',
          latitude: 22.3569,
          longitude: 91.7832,
        ),
      );
      expect(results[1].cityName, 'Kyoto');
      expect(results[1].country, 'JP');
    });

    test(
      'returns empty list when geocoding succeeds with no results key',
      () async {
        final service = WeatherDaylightService(
          httpClient: MockClient(
            (_) async => http.Response('{"generationtime_ms": 0.4}', 200),
          ),
        );

        final results = await service.searchCities('zzzzzznonexistent');
        expect(results, isEmpty);
      },
    );

    test(
      'falls back to case-insensitive presetLocations filtering when offline',
      () async {
        final service = WeatherDaylightService(
          httpClient: MockClient((_) async {
            throw const SocketException('Offline');
          }),
        );

        final dhakaMatch = await service.searchCities('dhA');
        expect(dhakaMatch, hasLength(1));
        expect(dhakaMatch.first.cityName, 'Dhaka');

        final unitedMatch = await service.searchCities('UNITED');
        expect(
          unitedMatch.map((l) => l.cityName),
          containsAll(<String>['London', 'New York', 'San Francisco']),
        );

        final noMatch = await service.searchCities('Atlantis');
        expect(noMatch, isEmpty);
      },
    );
  });
}
