import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Immutable geographic city/coordinate selection for weather and daylight.
@immutable
class WeatherLocation {
  const WeatherLocation({
    required this.cityName,
    this.country,
    required this.latitude,
    required this.longitude,
  });

  /// Curated offline global city presets so 100% offline users can still pick
  /// a city for accurate astronomical sunrise and sunset times.
  static const List<WeatherLocation> presetLocations = [
    WeatherLocation(
      cityName: 'Dhaka',
      country: 'Bangladesh',
      latitude: 23.8103,
      longitude: 90.4125,
    ),
    WeatherLocation(
      cityName: 'London',
      country: 'United Kingdom',
      latitude: 51.5072,
      longitude: -0.1276,
    ),
    WeatherLocation(
      cityName: 'New York',
      country: 'United States',
      latitude: 40.7128,
      longitude: -74.0060,
    ),
    WeatherLocation(
      cityName: 'Tokyo',
      country: 'Japan',
      latitude: 35.6762,
      longitude: 139.6503,
    ),
    WeatherLocation(
      cityName: 'Sydney',
      country: 'Australia',
      latitude: -33.8688,
      longitude: 151.2093,
    ),
    WeatherLocation(
      cityName: 'Singapore',
      country: 'Singapore',
      latitude: 1.3521,
      longitude: 103.8198,
    ),
    WeatherLocation(
      cityName: 'San Francisco',
      country: 'United States',
      latitude: 37.7749,
      longitude: -122.4194,
    ),
    WeatherLocation(
      cityName: 'Berlin',
      country: 'Germany',
      latitude: 52.5200,
      longitude: 13.4050,
    ),
  ];

  final String cityName;
  final String? country;
  final double latitude;
  final double longitude;

  /// Human-readable location label (`City, Country` or `City`).
  String get displayLabel {
    final trimmedCountry = country?.trim();
    if (trimmedCountry != null && trimmedCountry.isNotEmpty) {
      return '$cityName, $trimmedCountry';
    }
    return cityName;
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'cityName': cityName,
      'country': country,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  factory WeatherLocation.fromJson(Map<String, dynamic> json) {
    final rawCity = json['cityName'];
    final rawLat = json['latitude'];
    final rawLon = json['longitude'];
    if (rawCity is! String || rawCity.trim().isEmpty) {
      throw const FormatException('Missing or invalid cityName');
    }
    if (rawLat is! num || !rawLat.isFinite) {
      throw const FormatException('Missing or invalid latitude');
    }
    if (rawLon is! num || !rawLon.isFinite) {
      throw const FormatException('Missing or invalid longitude');
    }
    final rawCountry = json['country'];
    return WeatherLocation(
      cityName: rawCity.trim(),
      country: rawCountry is String && rawCountry.trim().isNotEmpty
          ? rawCountry.trim()
          : null,
      latitude: rawLat.toDouble(),
      longitude: rawLon.toDouble(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WeatherLocation &&
        other.cityName == cityName &&
        other.country == country &&
        other.latitude == latitude &&
        other.longitude == longitude;
  }

  @override
  int get hashCode => Object.hash(cityName, country, latitude, longitude);

  @override
  String toString() {
    return 'WeatherLocation(cityName: $cityName, country: $country, '
        'latitude: $latitude, longitude: $longitude)';
  }
}

/// Immutable cached weather & daylight snapshot for the Today Dashboard.
///
/// Directly exposes `temperatureC`, `humidityPercent`, `sunrise`, and `sunset`
/// for mapping into `TodayWeatherContext`.
@immutable
class CachedWeatherSnapshot {
  const CachedWeatherSnapshot({
    required this.temperatureC,
    required this.humidityPercent,
    required this.sunrise,
    required this.sunset,
    required this.fetchedAt,
    required this.location,
    required this.isOfflineFallback,
  });

  final int temperatureC;
  final int humidityPercent;
  final DateTime sunrise;
  final DateTime sunset;
  final DateTime fetchedAt;
  final WeatherLocation? location;
  final bool isOfflineFallback;

  /// Returns `true` when [now] is at or after [fetchedAt] and within [ttl].
  bool isFresh(DateTime now, {Duration ttl = const Duration(hours: 3)}) {
    final age = now.difference(fetchedAt);
    return !age.isNegative && age < ttl;
  }

  CachedWeatherSnapshot copyWith({
    int? temperatureC,
    int? humidityPercent,
    DateTime? sunrise,
    DateTime? sunset,
    DateTime? fetchedAt,
    WeatherLocation? location,
    bool clearLocation = false,
    bool? isOfflineFallback,
  }) {
    return CachedWeatherSnapshot(
      temperatureC: temperatureC ?? this.temperatureC,
      humidityPercent: humidityPercent ?? this.humidityPercent,
      sunrise: sunrise ?? this.sunrise,
      sunset: sunset ?? this.sunset,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      location: clearLocation ? null : (location ?? this.location),
      isOfflineFallback: isOfflineFallback ?? this.isOfflineFallback,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'temperatureC': temperatureC,
      'humidityPercent': humidityPercent,
      'sunrise': sunrise.toIso8601String(),
      'sunset': sunset.toIso8601String(),
      'fetchedAt': fetchedAt.toIso8601String(),
      'location': location?.toJson(),
      'isOfflineFallback': isOfflineFallback,
    };
  }

  factory CachedWeatherSnapshot.fromJson(Map<String, dynamic> json) {
    final rawTemp = json['temperatureC'];
    final rawHumidity = json['humidityPercent'];
    final rawSunrise = json['sunrise'];
    final rawSunset = json['sunset'];
    final rawFetchedAt = json['fetchedAt'];
    final rawLocation = json['location'];
    final rawIsOfflineFallback = json['isOfflineFallback'];

    if (rawTemp is! num || !rawTemp.isFinite) {
      throw const FormatException('Invalid temperatureC');
    }
    if (rawHumidity is! num || !rawHumidity.isFinite) {
      throw const FormatException('Invalid humidityPercent');
    }
    if (rawSunrise is! String ||
        rawSunset is! String ||
        rawFetchedAt is! String) {
      throw const FormatException('Invalid timestamp string');
    }

    final sunrise = DateTime.parse(rawSunrise);
    final sunset = DateTime.parse(rawSunset);
    final fetchedAt = DateTime.parse(rawFetchedAt);

    WeatherLocation? location;
    if (rawLocation is Map<String, dynamic>) {
      location = WeatherLocation.fromJson(rawLocation);
    } else if (rawLocation is Map) {
      location = WeatherLocation.fromJson(
        Map<String, dynamic>.from(rawLocation),
      );
    }

    return CachedWeatherSnapshot(
      temperatureC: rawTemp.round(),
      humidityPercent: rawHumidity.round().clamp(0, 100),
      sunrise: sunrise,
      sunset: sunset,
      fetchedAt: fetchedAt,
      location: location,
      isOfflineFallback: rawIsOfflineFallback is bool
          ? rawIsOfflineFallback
          : false,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CachedWeatherSnapshot &&
        other.temperatureC == temperatureC &&
        other.humidityPercent == humidityPercent &&
        other.sunrise == sunrise &&
        other.sunset == sunset &&
        other.fetchedAt == fetchedAt &&
        other.location == location &&
        other.isOfflineFallback == isOfflineFallback;
  }

  @override
  int get hashCode => Object.hash(
    temperatureC,
    humidityPercent,
    sunrise,
    sunset,
    fetchedAt,
    location,
    isOfflineFallback,
  );

  @override
  String toString() {
    return 'CachedWeatherSnapshot(temperatureC: $temperatureC, '
        'humidityPercent: $humidityPercent, sunrise: $sunrise, sunset: $sunset, '
        'fetchedAt: $fetchedAt, location: $location, '
        'isOfflineFallback: $isOfflineFallback)';
  }
}

/// Pure Dart offline astronomical sunrise/sunset calculator using the NOAA
/// general solar position equations with standard official zenith `90.833°`.
class SolarDaylightCalculator {
  const SolarDaylightCalculator._();

  static const double _officialZenithDegrees = 90.833;

  /// Returns the safe default local daylight window (`06:00` – `18:00`) on [date].
  static ({DateTime sunrise, DateTime sunset}) defaultDaylight(DateTime date) {
    if (date.isUtc) {
      return (
        sunrise: DateTime.utc(date.year, date.month, date.day, 6, 0),
        sunset: DateTime.utc(date.year, date.month, date.day, 18, 0),
      );
    }
    return (
      sunrise: DateTime(date.year, date.month, date.day, 6, 0),
      sunset: DateTime(date.year, date.month, date.day, 18, 0),
    );
  }

  /// Calculates astronomical sunrise and sunset for [date] at ([latitude],
  /// [longitude]) using NOAA solar equations (zenith `90.833°`).
  ///
  /// Uses [timeZoneOffset] when provided, or [date.timeZoneOffset] otherwise.
  /// Gracefully clamps polar night, midnight sun, and invalid coordinates to
  /// `06:00` – `18:00` so UI widgets never receive `NaN` or inverted times.
  static ({DateTime sunrise, DateTime sunset}) calculate({
    required DateTime date,
    required double latitude,
    required double longitude,
    Duration? timeZoneOffset,
  }) {
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90.0 ||
        latitude > 90.0 ||
        longitude < -180.0 ||
        longitude > 180.0) {
      return defaultDaylight(date);
    }

    final startOfYear = DateTime.utc(date.year, 1, 1);
    final dayUtc = DateTime.utc(date.year, date.month, date.day);
    final dayOfYear = dayUtc.difference(startOfYear).inDays + 1;

    final isLeapYear =
        (date.year % 4 == 0 && date.year % 100 != 0) || (date.year % 400 == 0);
    final daysInYear = isLeapYear ? 366.0 : 365.0;

    // Fractional year (radians) evaluated at local noon.
    final gamma = (2.0 * math.pi / daysInYear) * (dayOfYear - 1);

    // Equation of time (minutes).
    final eqTime =
        229.18 *
        (0.000075 +
            0.001868 * math.cos(gamma) -
            0.032077 * math.sin(gamma) -
            0.014615 * math.cos(2 * gamma) -
            0.040849 * math.sin(2 * gamma));

    // Solar declination angle (radians).
    final decl =
        0.006918 -
        0.399912 * math.cos(gamma) +
        0.070257 * math.sin(gamma) -
        0.006758 * math.cos(2 * gamma) +
        0.000907 * math.sin(2 * gamma) -
        0.002697 * math.cos(3 * gamma) +
        0.00148 * math.sin(3 * gamma);

    final latRad = _degToRad(latitude);
    final zenithRad = _degToRad(_officialZenithDegrees);
    final denominator = math.cos(latRad) * math.cos(decl);
    if (!denominator.isFinite || denominator.abs() < 1e-12) {
      return defaultDaylight(date);
    }

    final cosHa =
        (math.cos(zenithRad) / denominator) -
        (math.tan(latRad) * math.tan(decl));

    // Polar night (cosHa > 1) or midnight sun (cosHa < -1).
    if (!cosHa.isFinite || cosHa > 1.0 || cosHa < -1.0) {
      return defaultDaylight(date);
    }

    final haDegrees = _radToDeg(math.acos(cosHa));
    if (!haDegrees.isFinite) {
      return defaultDaylight(date);
    }

    final offsetMinutes =
        (timeZoneOffset ?? date.timeZoneOffset).inMinutes.toDouble();

    final sunriseUtcMinutes = 720.0 - 4.0 * (longitude + haDegrees) - eqTime;
    final sunsetUtcMinutes = 720.0 - 4.0 * (longitude - haDegrees) - eqTime;

    final sunriseLocalSeconds =
        ((sunriseUtcMinutes + offsetMinutes) * 60.0).round();
    final sunsetLocalSeconds =
        ((sunsetUtcMinutes + offsetMinutes) * 60.0).round();

    final dayStart = date.isUtc
        ? DateTime.utc(date.year, date.month, date.day)
        : DateTime(date.year, date.month, date.day);

    final sunrise = dayStart.add(Duration(seconds: sunriseLocalSeconds));
    final sunset = dayStart.add(Duration(seconds: sunsetLocalSeconds));

    if (!sunset.isAfter(sunrise)) {
      return defaultDaylight(date);
    }

    return (sunrise: sunrise, sunset: sunset);
  }

  static double _degToRad(double degrees) => degrees * math.pi / 180.0;
  static double _radToDeg(double radians) => radians * 180.0 / math.pi;
}

/// Offline-safe weather & daylight service backed by Open-Meteo (no API key)
/// with local `SharedPreferences` caching and astronomical sunrise/sunset fallback.
class WeatherDaylightService {
  WeatherDaylightService({
    http.Client? httpClient,
    this._preferences,
    Future<SharedPreferences> Function()? preferencesLoader,
    DateTime Function()? clock,
    this.cacheTtl = defaultCacheTtl,
    this.forecastTimeout = const Duration(seconds: 6),
    this.geocodingTimeout = const Duration(seconds: 5),
  }) : _httpClient = httpClient ?? http.Client(),
       _ownsHttpClient = httpClient == null,
       _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance,
       _clock = clock ?? DateTime.now;

  static const String locationPrefsKey = 'leafia_weather_location_v1';
  static const String cachePrefsKey = 'leafia_weather_cache_v1';
  static const int defaultTemperatureC = 22;
  static const int defaultHumidityPercent = 64;
  static const Duration defaultCacheTtl = Duration(hours: 3);

  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final SharedPreferences? _preferences;
  final Future<SharedPreferences> Function() _preferencesLoader;
  final DateTime Function() _clock;
  final Duration cacheTtl;
  final Duration forecastTimeout;
  final Duration geocodingTimeout;

  Future<SharedPreferences> _getPrefs() async {
    final instance = _preferences;
    if (instance != null) return instance;
    return _preferencesLoader();
  }

  /// Releases the internal HTTP client if it was created by this service.
  void dispose() {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
  }

  /// Loads the saved user-selected [WeatherLocation], or `null` if unset.
  Future<WeatherLocation?> loadSavedLocation() async {
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(locationPrefsKey);
      if (raw == null || raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return WeatherLocation.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  /// Persists [location], or clears both location and cached weather when `null`.
  Future<void> saveLocation(WeatherLocation? location) async {
    final prefs = await _getPrefs();
    if (location == null) {
      await prefs.remove(locationPrefsKey);
      await prefs.remove(cachePrefsKey);
      return;
    }

    final existing = await loadSavedLocation();
    if (existing != null && existing != location) {
      await prefs.remove(cachePrefsKey);
    }
    await prefs.setString(locationPrefsKey, jsonEncode(location.toJson()));
  }

  /// Loads the last cached [CachedWeatherSnapshot], or `null` if none/invalid.
  Future<CachedWeatherSnapshot?> loadCachedWeather() async {
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(cachePrefsKey);
      if (raw == null || raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return CachedWeatherSnapshot.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  /// Fetches or retrieves cached weather & daylight for today.
  ///
  /// Never throws: gracefully falls back to cached temp/humidity or default
  /// `22°C / 64%` paired with offline astronomical sunrise/sunset.
  Future<CachedWeatherSnapshot> getWeatherForToday({
    DateTime? now,
    bool forceRefresh = false,
  }) async {
    final currentTime = now ?? _clock();
    final savedLocation = await loadSavedLocation();

    if (savedLocation == null) {
      final daylight = SolarDaylightCalculator.defaultDaylight(currentTime);
      return CachedWeatherSnapshot(
        temperatureC: defaultTemperatureC,
        humidityPercent: defaultHumidityPercent,
        sunrise: daylight.sunrise,
        sunset: daylight.sunset,
        fetchedAt: currentTime,
        location: null,
        isOfflineFallback: true,
      );
    }

    final cached = await loadCachedWeather();
    final matchingCached =
        (cached != null && cached.location == savedLocation) ? cached : null;

    if (matchingCached != null &&
        !forceRefresh &&
        !matchingCached.isOfflineFallback &&
        matchingCached.isFresh(currentTime, ttl: cacheTtl)) {
      if (_isSameCalendarDate(matchingCached.sunrise, currentTime) &&
          _isSameCalendarDate(matchingCached.sunset, currentTime)) {
        return matchingCached;
      }
      final reanchored = SolarDaylightCalculator.calculate(
        date: currentTime,
        latitude: savedLocation.latitude,
        longitude: savedLocation.longitude,
      );
      return matchingCached.copyWith(
        sunrise: reanchored.sunrise,
        sunset: reanchored.sunset,
      );
    }

    try {
      final fresh = await _fetchForecast(
        location: savedLocation,
        now: currentTime,
      );
      if (fresh != null) {
        await _saveCachedWeather(fresh);
        return fresh;
      }
    } catch (_) {
      // Fall through to offline fallback below; never throw.
    }

    final fallbackDaylight = SolarDaylightCalculator.calculate(
      date: currentTime,
      latitude: savedLocation.latitude,
      longitude: savedLocation.longitude,
    );

    if (matchingCached != null) {
      return CachedWeatherSnapshot(
        temperatureC: matchingCached.temperatureC,
        humidityPercent: matchingCached.humidityPercent,
        sunrise: fallbackDaylight.sunrise,
        sunset: fallbackDaylight.sunset,
        fetchedAt: matchingCached.fetchedAt,
        location: savedLocation,
        isOfflineFallback: true,
      );
    }

    return CachedWeatherSnapshot(
      temperatureC: defaultTemperatureC,
      humidityPercent: defaultHumidityPercent,
      sunrise: fallbackDaylight.sunrise,
      sunset: fallbackDaylight.sunset,
      fetchedAt: currentTime,
      location: savedLocation,
      isOfflineFallback: true,
    );
  }

  /// Searches global cities via Open-Meteo Geocoding API (no API key).
  ///
  /// Returns [WeatherLocation.presetLocations] when [query] is empty, and falls
  /// back to case-insensitive filtering of presets when offline. Never throws.
  Future<List<WeatherLocation>> searchCities(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return WeatherLocation.presetLocations;
    }

    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': trimmed,
      'count': '6',
      'language': 'en',
      'format': 'json',
    });

    try {
      final response = await _httpClient.get(uri).timeout(geocodingTimeout);
      if (response.statusCode != 200) {
        return _filterPresetLocations(trimmed);
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        return _filterPresetLocations(trimmed);
      }

      final results = decoded['results'];
      if (results == null) {
        return const <WeatherLocation>[];
      }
      if (results is! List) {
        return _filterPresetLocations(trimmed);
      }

      final parsed = <WeatherLocation>[];
      for (final item in results) {
        if (item is! Map) continue;
        final name = item['name'];
        final lat = item['latitude'];
        final lon = item['longitude'];
        if (name is! String ||
            name.trim().isEmpty ||
            lat is! num ||
            !lat.isFinite ||
            lon is! num ||
            !lon.isFinite) {
          continue;
        }
        final rawCountry = item['country'] ?? item['country_code'];
        parsed.add(
          WeatherLocation(
            cityName: name.trim(),
            country: rawCountry is String && rawCountry.trim().isNotEmpty
                ? rawCountry.trim()
                : null,
            latitude: lat.toDouble(),
            longitude: lon.toDouble(),
          ),
        );
      }
      return List<WeatherLocation>.unmodifiable(parsed);
    } catch (_) {
      return _filterPresetLocations(trimmed);
    }
  }

  Future<CachedWeatherSnapshot?> _fetchForecast({
    required WeatherLocation location,
    required DateTime now,
  }) async {
    final uri = Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=${location.latitude}'
      '&longitude=${location.longitude}'
      '&current=temperature_2m,relative_humidity_2m'
      '&daily=sunrise,sunset'
      '&timezone=auto'
      '&forecast_days=1',
    );

    final response = await _httpClient.get(uri).timeout(forecastTimeout);
    if (response.statusCode != 200) return null;

    final decoded = jsonDecode(response.body);
    if (decoded is! Map) return null;

    final current = decoded['current'];
    if (current is! Map) return null;

    final rawTemp = current['temperature_2m'];
    final rawHumidity = current['relative_humidity_2m'];
    if (rawTemp is! num ||
        !rawTemp.isFinite ||
        rawHumidity is! num ||
        !rawHumidity.isFinite) {
      return null;
    }

    final parsedDaylight = _parseDailySunTimes(decoded['daily']);
    final daylight =
        parsedDaylight ??
        SolarDaylightCalculator.calculate(
          date: now,
          latitude: location.latitude,
          longitude: location.longitude,
        );

    return CachedWeatherSnapshot(
      temperatureC: rawTemp.round(),
      humidityPercent: rawHumidity.round().clamp(0, 100),
      sunrise: daylight.sunrise,
      sunset: daylight.sunset,
      fetchedAt: now,
      location: location,
      isOfflineFallback: false,
    );
  }

  ({DateTime sunrise, DateTime sunset})? _parseDailySunTimes(Object? daily) {
    if (daily is! Map) return null;
    final sunrises = daily['sunrise'];
    final sunsets = daily['sunset'];
    if (sunrises is! List ||
        sunsets is! List ||
        sunrises.isEmpty ||
        sunsets.isEmpty) {
      return null;
    }
    final firstSunrise = sunrises.first;
    final firstSunset = sunsets.first;
    if (firstSunrise is! String || firstSunset is! String) return null;

    final sunrise = DateTime.tryParse(firstSunrise);
    final sunset = DateTime.tryParse(firstSunset);
    if (sunrise == null || sunset == null || !sunset.isAfter(sunrise)) {
      return null;
    }
    return (sunrise: sunrise, sunset: sunset);
  }

  Future<void> _saveCachedWeather(CachedWeatherSnapshot snapshot) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(cachePrefsKey, jsonEncode(snapshot.toJson()));
    } catch (_) {
      // Cache persistence errors must never break weather reads.
    }
  }

  static List<WeatherLocation> _filterPresetLocations(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return WeatherLocation.presetLocations;
    return List<WeatherLocation>.unmodifiable(
      WeatherLocation.presetLocations.where((loc) {
        final cityMatch = loc.cityName.toLowerCase().contains(normalized);
        final countryMatch =
            loc.country?.toLowerCase().contains(normalized) ?? false;
        return cityMatch || countryMatch;
      }),
    );
  }

  static bool _isSameCalendarDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
