import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:leafia/data/db/daos/plants_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/seed/plant_encyclopedia.dart';

/// Injectable source of real-time ambient light readings (in Lux).
///
/// Production uses [PlatformAmbientLightSource] on Android (`Sensor.TYPE_LIGHT`);
/// devices without a light sensor (or tests) gracefully fall back to manual input
/// or an injected stream.
abstract interface class LightMeterSource {
  /// Whether a hardware ambient light sensor is available on this device.
  Future<bool> hasSensor();

  /// Broadcast or single-subscription stream emitting Lux readings (>= 0).
  Stream<double> watchLux();
}

/// Native Android `Sensor.TYPE_LIGHT` bridge via EventChannel + MethodChannel.
class PlatformAmbientLightSource implements LightMeterSource {
  PlatformAmbientLightSource({
    EventChannel? eventChannel,
    MethodChannel? methodChannel,
  }) : _eventChannel =
           eventChannel ?? const EventChannel('com.leafia.leafia/ambient_light'),
       _methodChannel =
           methodChannel ??
           const MethodChannel('com.leafia.leafia/ambient_light_control');

  final EventChannel _eventChannel;
  final MethodChannel _methodChannel;

  @override
  Future<bool> hasSensor() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final result = await _methodChannel.invokeMethod<bool>(
        'hasAmbientLightSensor',
      );
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Stream<double> watchLux() {
    if (kIsWeb || !Platform.isAndroid) {
      return const Stream<double>.empty();
    }
    try {
      return _eventChannel.receiveBroadcastStream().map((dynamic event) {
        if (event is num) {
          final value = event.toDouble();
          return value.isFinite && value >= 0 ? value : 0.0;
        }
        return 0.0;
      });
    } on PlatformException {
      return const Stream<double>.empty();
    } on MissingPluginException {
      return const Stream<double>.empty();
    }
  }
}

/// Descriptive metadata for one of Leafia's 4 [LightLevel] Lux bands.
class LightBandInfo {
  const LightBandInfo({
    required this.level,
    required this.rangeLabel,
    required this.shortAdvice,
    required this.windowGuidance,
  });

  final LightLevel level;
  final String rangeLabel;
  final String shortAdvice;
  final String windowGuidance;
}

/// Timestamped Lux measurement used by [LuxStabilityAverager].
class LuxSample {
  const LuxSample({required this.lux, required this.timestamp});

  final double lux;
  final DateTime timestamp;
}

/// State snapshot from a 3-second stability averaging hold.
class LuxStabilitySnapshot {
  const LuxStabilitySnapshot({
    required this.sampleCount,
    required this.averageLux,
    required this.progress,
    required this.isComplete,
    required this.isSteady,
  });

  final int sampleCount;
  final double averageLux;

  /// Completion fraction from `0.0` to `1.0` over the hold duration.
  final double progress;

  /// Whether the full hold duration has elapsed.
  final bool isComplete;

  /// Whether sample dispersion stays within a reasonable indoor variance band.
  final bool isSteady;
}

/// Accumulates Lux samples over a fixed window (default 3 seconds) to compute
/// a stabilized spot reading before saving to a Space.
class LuxStabilityAverager {
  LuxStabilityAverager({
    this.holdDuration = const Duration(seconds: 3),
  });

  final Duration holdDuration;
  final List<LuxSample> _samples = [];
  DateTime? _startedAt;

  bool get isRunning => _startedAt != null;

  void start(DateTime now, {double? initialLux}) {
    _startedAt = now;
    _samples.clear();
    if (initialLux != null) {
      _samples.add(LuxSample(lux: initialLux.clamp(0, 100000), timestamp: now));
    }
  }

  void reset() {
    _startedAt = null;
    _samples.clear();
  }

  LuxStabilitySnapshot addSample(double lux, DateTime now) {
    _startedAt ??= now;
    final clamped = lux.isFinite ? lux.clamp(0.0, 100000.0) : 0.0;
    _samples.add(LuxSample(lux: clamped, timestamp: now));
    return evaluate(now);
  }

  LuxStabilitySnapshot evaluate(DateTime now) {
    final start = _startedAt;
    if (start == null || _samples.isEmpty) {
      return const LuxStabilitySnapshot(
        sampleCount: 0,
        averageLux: 0,
        progress: 0,
        isComplete: false,
        isSteady: true,
      );
    }

    final elapsedMs = now.difference(start).inMilliseconds;
    final totalMs = math.max(1, holdDuration.inMilliseconds);
    final progress = (elapsedMs / totalMs).clamp(0.0, 1.0);

    var sum = 0.0;
    var minVal = _samples.first.lux;
    var maxVal = _samples.first.lux;
    for (final sample in _samples) {
      sum += sample.lux;
      if (sample.lux < minVal) minVal = sample.lux;
      if (sample.lux > maxVal) maxVal = sample.lux;
    }
    final avg = sum / _samples.length;
    final spread = maxVal - minVal;
    // Steady when spread is <= 25% of average (or within 150 lux in dim spots).
    final threshold = math.max(150.0, avg * 0.25);
    final isSteady = spread <= threshold;

    return LuxStabilitySnapshot(
      sampleCount: _samples.length,
      averageLux: avg,
      progress: progress,
      isComplete: elapsedMs >= totalMs,
      isSteady: isSteady,
    );
  }
}

/// Match result for a user's existing potted plant at a measured Lux spot.
class CollectionSpotMatch {
  const CollectionSpotMatch({
    required this.summary,
    required this.encyclopediaEntry,
    required this.isIdealMatch,
    required this.matchReason,
  });

  final PlantSummary summary;
  final PlantEncyclopediaEntry? encyclopediaEntry;
  final bool isIdealMatch;
  final String matchReason;
}

/// Match result for an offline Encyclopedia species at a measured Lux spot.
class EncyclopediaSpotMatch {
  const EncyclopediaSpotMatch({
    required this.entry,
    required this.isExactLuxRange,
    required this.fitLabel,
  });

  final PlantEncyclopediaEntry entry;
  final bool isExactLuxRange;
  final String fitLabel;
}

/// Domain service for Lux ↔ Foot-Candles conversion, Leafia 4-tier `LightLevel`
/// classification, dial scaling, and "Best Plants for This Spot" matching.
class LightMeterService {
  const LightMeterService();

  /// Exact standard conversion factor: `1 foot-candle ≈ 10.764 lux`.
  static const double luxPerFootCandle = 10.764;

  /// Band thresholds from `PHASE2_SPEC.md` (Milestone 7):
  /// - `< 500 lux` → Low Light
  /// - `500 – 2,500 lux` → Medium Indirect
  /// - `2,500 – 10,000 lux` → Bright Indirect
  /// - `> 10,000 lux` → Partial Direct
  static const int lowUpperBoundLux = 500;
  static const int mediumUpperBoundLux = 2500;
  static const int brightUpperBoundLux = 10000;

  /// Converts ambient illuminance in Lux to Foot-Candles (`fc`).
  static double luxToFootCandles(double lux) {
    if (!lux.isFinite || lux <= 0) return 0;
    return lux / luxPerFootCandle;
  }

  /// Converts Foot-Candles (`fc`) to Lux.
  static double footCandlesToLux(double footCandles) {
    if (!footCandles.isFinite || footCandles <= 0) return 0;
    return footCandles * luxPerFootCandle;
  }

  /// Classifies a Lux measurement into Leafia's 4 [LightLevel] tiers.
  static LightLevel classifyLux(double lux) {
    final safeLux = (!lux.isFinite || lux < 0) ? 0.0 : lux;
    if (safeLux < lowUpperBoundLux) {
      return LightLevel.low;
    }
    if (safeLux < mediumUpperBoundLux) {
      return LightLevel.mediumIndirect;
    }
    if (safeLux <= brightUpperBoundLux) {
      return LightLevel.brightIndirect;
    }
    return LightLevel.partialDirect;
  }

  /// Returns descriptive range and window placement guidance for [level].
  static LightBandInfo bandInfoFor(LightLevel level) {
    return switch (level) {
      LightLevel.low => const LightBandInfo(
        level: LightLevel.low,
        rangeLabel: '< 500 lux',
        shortAdvice: 'Shade-tolerant foliage & low-light classics',
        windowGuidance:
            'Interior shelves, north-facing corners, or 2–3 m back from a bright window.',
      ),
      LightLevel.mediumIndirect => const LightBandInfo(
        level: LightLevel.mediumIndirect,
        rangeLabel: '500 – 2,500 lux',
        shortAdvice: 'Gentle filtered glow for tropicals & ferns',
        windowGuidance:
            '1–2 m from an east/west window or behind a sheer curtain.',
      ),
      LightLevel.brightIndirect => const LightBandInfo(
        level: LightLevel.brightIndirect,
        rangeLabel: '2,500 – 10,000 lux',
        shortAdvice: 'Sweet spot for most aroids, ficus & variegated leaves',
        windowGuidance:
            'Right next to a bright unobstructed window or shaded veranda without harsh midday glare.',
      ),
      LightLevel.partialDirect => const LightBandInfo(
        level: LightLevel.partialDirect,
        rangeLabel: '> 10,000 lux',
        shortAdvice: 'Sun-loving succulents, herbs, citrus & cacti',
        windowGuidance:
            'Direct morning/late-afternoon sunbeams on a sunny veranda or south/west sill.',
      ),
    };
  }

  /// Maps a Lux reading onto a visually even `0.0..1.0` arc dial fraction where
  /// each of the 4 [LightLevel] tiers occupies roughly 25% of the arc:
  /// - `0.00..0.25`: `0 – 500 lux` (Low)
  /// - `0.25..0.50`: `500 – 2,500 lux` (Medium Indirect)
  /// - `0.50..0.75`: `2,500 – 10,000 lux` (Bright Indirect)
  /// - `0.75..1.00`: `10,000 – 30,000+ lux` (Partial Direct)
  static double luxToDialFraction(double lux) {
    final safeLux = (!lux.isFinite || lux <= 0) ? 0.0 : lux;
    if (safeLux < lowUpperBoundLux) {
      return (safeLux / lowUpperBoundLux) * 0.25;
    }
    if (safeLux < mediumUpperBoundLux) {
      return 0.25 +
          ((safeLux - lowUpperBoundLux) /
                  (mediumUpperBoundLux - lowUpperBoundLux)) *
              0.25;
    }
    if (safeLux <= brightUpperBoundLux) {
      return 0.50 +
          ((safeLux - mediumUpperBoundLux) /
                  (brightUpperBoundLux - mediumUpperBoundLux)) *
              0.25;
    }
    final upperRatio = ((safeLux - brightUpperBoundLux) / 20000.0).clamp(
      0.0,
      1.0,
    );
    return 0.75 + upperRatio * 0.25;
  }

  /// Inverse of [luxToDialFraction] so manual slider control smoothly sweeps
  /// across all 4 light bands without squishing low-light readings.
  static double dialFractionToLux(double fraction) {
    final t = fraction.clamp(0.0, 1.0);
    if (t < 0.25) {
      return (t / 0.25) * lowUpperBoundLux;
    }
    if (t < 0.50) {
      return lowUpperBoundLux +
          ((t - 0.25) / 0.25) * (mediumUpperBoundLux - lowUpperBoundLux);
    }
    if (t < 0.75) {
      return mediumUpperBoundLux +
          ((t - 0.50) / 0.25) * (brightUpperBoundLux - mediumUpperBoundLux);
    }
    return brightUpperBoundLux + ((t - 0.75) / 0.25) * 20000.0;
  }

  /// Formats integer Lux with thousands separators (e.g. `4,250 lux`).
  static String formatLux(double lux) {
    final rounded = (!lux.isFinite || lux < 0) ? 0 : lux.round();
    final raw = rounded.toString();
    if (raw.length <= 3) return '$raw lux';
    final buf = StringBuffer();
    final mod = raw.length % 3;
    if (mod > 0) {
      buf.write(raw.substring(0, mod));
      if (raw.length > mod) buf.write(',');
    }
    for (var i = mod; i < raw.length; i += 3) {
      if (i > mod) buf.write(',');
      buf.write(raw.substring(i, i + 3));
    }
    return '$buf lux';
  }

  /// Formats Foot-Candles compactly (e.g. `395 fc` or `18.5 fc`).
  static String formatFootCandles(double lux) {
    final fc = luxToFootCandles(lux);
    if (fc < 100) {
      return '${fc.toStringAsFixed(1)} fc';
    }
    return '${fc.round()} fc';
  }

  /// Matches the user's own potted plants against a measured [lux] spot.
  static List<CollectionSpotMatch> matchCollectionForLux(
    double lux,
    List<PlantSummary> collection,
  ) {
    final band = classifyLux(lux);
    final roundedLux = lux.round();
    final matches = <CollectionSpotMatch>[];

    for (final summary in collection) {
      final entry = PlantEncyclopedia.findMatch(
        speciesName: summary.plant.speciesName,
        commonName: summary.plant.nickname,
      );

      if (entry != null) {
        final inExactLux = entry.luxRange.contains(roundedLux);
        final inBufferedLux =
            roundedLux >= (entry.luxRange.min * 0.8).round() &&
            roundedLux <= (entry.luxRange.max * 1.2).round();
        final matchesBand = entry.recommendedLight == band;

        if (inExactLux) {
          matches.add(
            CollectionSpotMatch(
              summary: summary,
              encyclopediaEntry: entry,
              isIdealMatch: true,
              matchReason:
                  'Ideal Lux match (${entry.luxRange.format(' lux', commaFormat: true)})',
            ),
          );
        } else if (matchesBand || inBufferedLux) {
          matches.add(
            CollectionSpotMatch(
              summary: summary,
              encyclopediaEntry: entry,
              isIdealMatch: false,
              matchReason: 'Thrives in ${entry.recommendedLight.displayName}',
            ),
          );
        }
      } else if (summary.space.lightLevel == band) {
        matches.add(
          CollectionSpotMatch(
            summary: summary,
            encyclopediaEntry: null,
            isIdealMatch: false,
            matchReason:
                'Matches current ${summary.space.name} light (${band.displayName})',
          ),
        );
      }
    }

    matches.sort((a, b) {
      if (a.isIdealMatch != b.isIdealMatch) {
        return a.isIdealMatch ? -1 : 1;
      }
      return a.summary.plant.nickname.compareTo(b.summary.plant.nickname);
    });
    return matches;
  }

  /// Matches the 90+ offline Plant Encyclopedia species for a measured [lux] spot.
  static List<EncyclopediaSpotMatch> matchEncyclopediaForLux(
    double lux, {
    bool petSafeOnly = false,
    int limit = 24,
  }) {
    final band = classifyLux(lux);
    final roundedLux = lux.round();
    final matches = <EncyclopediaSpotMatch>[];

    for (final entry in PlantEncyclopedia.all) {
      if (petSafeOnly && !entry.petSafe) continue;

      final inExactRange = entry.luxRange.contains(roundedLux);
      final matchesBand = entry.recommendedLight == band;
      final inTolerance =
          roundedLux >= (entry.luxRange.min * 0.8).round() &&
          roundedLux <= (entry.luxRange.max * 1.2).round();

      if (inExactRange) {
        matches.add(
          EncyclopediaSpotMatch(
            entry: entry,
            isExactLuxRange: true,
            fitLabel: 'Ideal (${entry.luxRange.format(' lux', commaFormat: true)})',
          ),
        );
      } else if (matchesBand || inTolerance) {
        matches.add(
          EncyclopediaSpotMatch(
            entry: entry,
            isExactLuxRange: false,
            fitLabel: 'Good fit • ${entry.recommendedLight.displayName}',
          ),
        );
      }
    }

    matches.sort((a, b) {
      if (a.isExactLuxRange != b.isExactLuxRange) {
        return a.isExactLuxRange ? -1 : 1;
      }
      // Prefer species whose lux midpoint is closest to the measured lux.
      final midA = (a.entry.luxRange.min + a.entry.luxRange.max) / 2.0;
      final midB = (b.entry.luxRange.min + b.entry.luxRange.max) / 2.0;
      final distCompare = (midA - lux).abs().compareTo((midB - lux).abs());
      if (distCompare != 0) return distCompare;
      return a.entry.commonName.compareTo(b.entry.commonName);
    });

    if (limit > 0 && matches.length > limit) {
      return matches.sublist(0, limit);
    }
    return matches;
  }
}
