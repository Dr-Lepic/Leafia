import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/core/services/light_meter_service.dart';
import 'package:leafia/core/services/openrouter_service.dart';

/// Injectable ambient light sensor source (overridden in tests for deterministic
/// Lux stream verification).
final lightMeterSourceProvider = Provider<LightMeterSource>((ref) {
  return PlatformAmbientLightSource();
});

/// Domain helper service for Lux classification, conversion, and spot matching.
final lightMeterServiceProvider = Provider<LightMeterService>((ref) {
  return const LightMeterService();
});

/// Injectable encrypted key-value store for optional OpenRouter BYOK credentials.
final secureKeyStoreProvider = Provider<SecureKeyStore>((ref) {
  return FlutterSecureKeyStore();
});

/// OpenRouter BYOK vision & chat client (defaults to `openrouter/free` with
/// automatic fallback routing).
final openRouterServiceProvider = Provider<OpenRouterService>((ref) {
  final service = OpenRouterService(
    keyStore: ref.watch(secureKeyStoreProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

/// Manages persisted OpenRouter BYOK settings (secure API key + model slug).
class OpenRouterConfigNotifier extends AsyncNotifier<OpenRouterConfig> {
  @override
  Future<OpenRouterConfig> build() async {
    final service = ref.watch(openRouterServiceProvider);
    return service.loadConfig();
  }

  Future<void> saveApiKey(String? apiKey) async {
    final service = ref.read(openRouterServiceProvider);
    await service.saveApiKey(apiKey);
    final updated = await service.loadConfig();
    state = AsyncData(updated);
  }

  Future<void> clearApiKey() async {
    final service = ref.read(openRouterServiceProvider);
    await service.saveApiKey(null);
    final updated = await service.loadConfig();
    state = AsyncData(updated);
  }

  Future<void> saveModelSlug(String? slug) async {
    final service = ref.read(openRouterServiceProvider);
    await service.saveModelSlug(slug);
    final updated = await service.loadConfig();
    state = AsyncData(updated);
  }

  Future<OpenRouterConnectionResult> testConnection({String? apiKeyOverride}) {
    return ref
        .read(openRouterServiceProvider)
        .testConnection(apiKeyOverride: apiKeyOverride);
  }

  Future<List<OpenRouterModelOption>> fetchFreeVisionModels() {
    return ref.read(openRouterServiceProvider).fetchFreeVisionModels();
  }
}

final openRouterConfigProvider =
    AsyncNotifierProvider<OpenRouterConfigNotifier, OpenRouterConfig>(
      OpenRouterConfigNotifier.new,
    );
