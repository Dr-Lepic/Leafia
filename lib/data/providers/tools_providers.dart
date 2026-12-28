import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/core/services/light_meter_service.dart';

/// Injectable ambient light sensor source (overridden in tests for deterministic
/// Lux stream verification).
final lightMeterSourceProvider = Provider<LightMeterSource>((ref) {
  return PlatformAmbientLightSource();
});

/// Domain helper service for Lux classification, conversion, and spot matching.
final lightMeterServiceProvider = Provider<LightMeterService>((ref) {
  return const LightMeterService();
});
