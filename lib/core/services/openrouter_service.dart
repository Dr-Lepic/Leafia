import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Abstraction over encrypted key-value storage for the user's BYOK OpenRouter
/// API key. Kept strictly outside SQLite and `leafia_photos/` so exported ZIP
/// backups never include credentials.
abstract interface class SecureKeyStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Production secure storage backed by `flutter_secure_storage`.
class FlutterSecureKeyStore implements SecureKeyStore {
  FlutterSecureKeyStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } on MissingPluginException {
      // Safe no-op in headless widget tests without platform channels.
    } on PlatformException {
      rethrow;
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } on MissingPluginException {
      // Safe no-op in headless widget tests without platform channels.
    } on PlatformException {
      rethrow;
    }
  }
}

/// Persisted OpenRouter BYOK settings (API key in [SecureKeyStore], model slug
/// in `SharedPreferences`).
class OpenRouterConfig {
  const OpenRouterConfig({
    this.apiKey,
    this.modelSlug = OpenRouterService.defaultModelSlug,
  });

  final String? apiKey;
  final String modelSlug;

  bool get hasApiKey => apiKey != null && apiKey!.trim().isNotEmpty;

  String get normalizedModelSlug {
    final trimmed = modelSlug.trim();
    return trimmed.isEmpty ? OpenRouterService.defaultModelSlug : trimmed;
  }

  /// Masked display preview (e.g. `sk-or-••••1234`) so raw keys are never logged.
  String get maskedApiKey {
    final raw = apiKey?.trim() ?? '';
    if (raw.isEmpty) return '';
    if (raw.length <= 8) return '••••••••';
    return '${raw.substring(0, 6)}••••${raw.substring(raw.length - 4)}';
  }

  OpenRouterConfig copyWith({
    String? apiKey,
    bool clearApiKey = false,
    String? modelSlug,
  }) {
    return OpenRouterConfig(
      apiKey: clearApiKey ? null : (apiKey ?? this.apiKey),
      modelSlug: modelSlug ?? this.modelSlug,
    );
  }
}

/// Free vision model option returned by `GET /api/v1/models`.
class OpenRouterModelOption {
  const OpenRouterModelOption({
    required this.id,
    required this.name,
    this.contextLength,
    this.description,
    this.isAutoRouter = false,
  });

  final String id;
  final String name;
  final int? contextLength;
  final String? description;
  final bool isAutoRouter;
}

/// Structured chat completion result returned by [OpenRouterService].
class OpenRouterCompletion {
  const OpenRouterCompletion({
    required this.content,
    required this.modelUsed,
  });

  final String content;
  final String modelUsed;
}

/// Result of a 1-tap Settings "Test Connection" check.
class OpenRouterConnectionResult {
  const OpenRouterConnectionResult({
    required this.ok,
    required this.message,
    this.keyLabel,
    this.isFreeTier,
  });

  final bool ok;
  final String message;
  final String? keyLabel;
  final bool? isFreeTier;
}

/// Classification of OpenRouter network/API failures for clean UX messaging
/// and graceful offline fallback.
enum OpenRouterErrorKind {
  missingApiKey,
  unauthorized,
  rateLimited,
  timeout,
  network,
  invalidResponse,
  serverError,
}

class OpenRouterException implements Exception {
  const OpenRouterException({
    required this.kind,
    required this.message,
    this.statusCode,
  });

  final OpenRouterErrorKind kind;
  final String message;
  final int? statusCode;

  @override
  String toString() => 'OpenRouterException($kind, $statusCode): $message';
}

/// Lightweight OpenAI-compatible OpenRouter BYOK client supporting base64 JPEG
/// vision inputs, automatic fallback to `openrouter/free`, live free-vision
/// model discovery, and clean error classification.
class OpenRouterService {
  OpenRouterService({
    http.Client? httpClient,
    SecureKeyStore? keyStore,
    Future<SharedPreferences> Function()? prefsProvider,
    this.timeout = const Duration(seconds: 30),
    this.enableImageCompression = true,
  }) : _injectedHttpClient = httpClient,
       _keyStore = keyStore ?? FlutterSecureKeyStore(),
       _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String defaultModelSlug = 'openrouter/free';
  static const String secureApiKeyStorageKey = 'leafia_openrouter_api_key';
  static const String modelSlugPrefsKey = 'leafia_openrouter_model_slug';

  static const String refererHeaderValue = 'https://leafia.app';
  static const String titleHeaderValue = 'Leafia';

  static final Uri _chatCompletionsUri = Uri.parse(
    'https://openrouter.ai/api/v1/chat/completions',
  );
  static final Uri _modelsUri = Uri.parse(
    'https://openrouter.ai/api/v1/models',
  );
  static final Uri _authKeyUri = Uri.parse(
    'https://openrouter.ai/api/v1/auth/key',
  );

  final http.Client? _injectedHttpClient;
  http.Client? _lazyHttpClient;
  final SecureKeyStore _keyStore;
  final Future<SharedPreferences> Function() _prefsProvider;
  final Duration timeout;
  final bool enableImageCompression;

  http.Client get _httpClient {
    return _injectedHttpClient ?? (_lazyHttpClient ??= http.Client());
  }

  void dispose() {
    _lazyHttpClient?.close();
    _lazyHttpClient = null;
  }

  /// Builds the ordered fallback model list (`[selectedSlug, 'openrouter/free']`
  /// when a custom slug is set, or `['openrouter/free']`).
  static List<String> buildFallbackModels(String? selectedSlug) {
    final normalized = (selectedSlug ?? '').trim();
    if (normalized.isEmpty || normalized == defaultModelSlug) {
      return const [defaultModelSlug];
    }
    return [normalized, defaultModelSlug];
  }

  /// Encodes JPEG bytes into a `data:image/jpeg;base64,...` data URI.
  static String encodeJpegDataUri(Uint8List jpegBytes) {
    return 'data:image/jpeg;base64,${base64Encode(jpegBytes)}';
  }

  /// Compresses raw image bytes into a compact JPEG suitable for OpenRouter
  /// vision calls (falling back to original bytes on unsupported platforms).
  Future<Uint8List> prepareVisionImageBytes(
    Uint8List rawBytes, {
    int quality = 78,
    int maxDimension = 1024,
  }) async {
    if (!enableImageCompression || kIsWeb) return rawBytes;
    if (Platform.environment.containsKey('FLUTTER_TEST')) return rawBytes;
    if (!(Platform.isAndroid || Platform.isIOS || Platform.isMacOS)) {
      return rawBytes;
    }
    try {
      final compressed = await FlutterImageCompress.compressWithList(
        rawBytes,
        minWidth: maxDimension,
        minHeight: maxDimension,
        quality: quality,
        format: CompressFormat.jpeg,
      );
      if (compressed.isNotEmpty) {
        return compressed;
      }
    } catch (_) {
      // Gracefully fall back to original bytes if native compressor unavailable.
    }
    return rawBytes;
  }

  /// Loads persisted OpenRouter API key (from secure storage) and model slug.
  Future<OpenRouterConfig> loadConfig() async {
    final key = await _keyStore.read(secureApiKeyStorageKey);
    String slug = defaultModelSlug;
    try {
      final prefs = await _prefsProvider();
      final savedSlug = prefs.getString(modelSlugPrefsKey);
      if (savedSlug != null && savedSlug.trim().isNotEmpty) {
        slug = savedSlug.trim();
      }
    } catch (_) {
      // Fall back to defaultModelSlug when SharedPreferences is unavailable.
    }
    return OpenRouterConfig(
      apiKey: (key != null && key.trim().isNotEmpty) ? key.trim() : null,
      modelSlug: slug,
    );
  }

  /// Saves (or clears when blank) the OpenRouter API key in secure storage.
  Future<void> saveApiKey(String? apiKey) async {
    final trimmed = apiKey?.trim() ?? '';
    if (trimmed.isEmpty) {
      await _keyStore.delete(secureApiKeyStorageKey);
    } else {
      await _keyStore.write(secureApiKeyStorageKey, trimmed);
    }
  }

  /// Persists the preferred OpenRouter model slug (blank resets to `openrouter/free`).
  Future<String> saveModelSlug(String? slug) async {
    final normalized = (slug == null || slug.trim().isEmpty)
        ? defaultModelSlug
        : slug.trim();
    try {
      final prefs = await _prefsProvider();
      await prefs.setString(modelSlugPrefsKey, normalized);
    } catch (_) {
      // Safe no-op in environments without SharedPreferences.
    }
    return normalized;
  }

  Map<String, String> _buildHeaders({String? apiKey}) {
    return <String, String>{
      'Content-Type': 'application/json',
      'HTTP-Referer': refererHeaderValue,
      'X-Title': titleHeaderValue,
      if (apiKey != null && apiKey.trim().isNotEmpty)
        'Authorization': 'Bearer ${apiKey.trim()}',
    };
  }

  /// Executes an OpenAI-compatible chat completion with optional base64 JPEG
  /// vision attachment and automatic fallback to `openrouter/free`.
  Future<OpenRouterCompletion> chatCompletion({
    required String systemPrompt,
    required String userPrompt,
    Uint8List? imageBytes,
    String? apiKeyOverride,
    String? modelSlugOverride,
    double temperature = 0.2,
    int maxTokens = 900,
  }) async {
    final config = await loadConfig();
    final apiKey = (apiKeyOverride ?? config.apiKey ?? '').trim();
    if (apiKey.isEmpty) {
      throw const OpenRouterException(
        kind: OpenRouterErrorKind.missingApiKey,
        message:
            'No OpenRouter API key configured. Add one in Settings or use the offline matcher.',
      );
    }

    final models = buildFallbackModels(modelSlugOverride ?? config.modelSlug);
    final Object userContent;
    if (imageBytes != null && imageBytes.isNotEmpty) {
      final prepared = await prepareVisionImageBytes(imageBytes);
      userContent = <Map<String, Object?>>[
        {'type': 'text', 'text': userPrompt},
        {
          'type': 'image_url',
          'image_url': {'url': encodeJpegDataUri(prepared)},
        },
      ];
    } else {
      userContent = userPrompt;
    }

    final payload = <String, Object?>{
      'model': models.first,
      'models': models,
      'route': 'fallback',
      'temperature': temperature,
      'max_tokens': maxTokens,
      'messages': [
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': userContent},
      ],
    };

    final http.Response response;
    try {
      response = await _httpClient
          .post(
            _chatCompletionsUri,
            headers: _buildHeaders(apiKey: apiKey),
            body: jsonEncode(payload),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const OpenRouterException(
        kind: OpenRouterErrorKind.timeout,
        message: 'OpenRouter request timed out. Please try again or use offline mode.',
      );
    } on SocketException {
      throw const OpenRouterException(
        kind: OpenRouterErrorKind.network,
        message: 'No internet connection. Switched to offline mode.',
      );
    } on http.ClientException {
      throw const OpenRouterException(
        kind: OpenRouterErrorKind.network,
        message: 'Could not reach OpenRouter. Check your connection or use offline mode.',
      );
    }

    _throwIfHttpError(response);

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Expected JSON object response');
      }
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) {
        throw const FormatException('Missing choices array in response');
      }
      final firstChoice = choices.first;
      if (firstChoice is! Map<String, dynamic>) {
        throw const FormatException('Invalid choice entry');
      }
      final message = firstChoice['message'];
      if (message is! Map<String, dynamic>) {
        throw const FormatException('Missing message object');
      }
      final contentText = _extractMessageText(message['content']);
      if (contentText.isEmpty) {
        throw const FormatException('Empty assistant response');
      }
      final modelUsed = (decoded['model'] is String &&
              (decoded['model'] as String).trim().isNotEmpty)
          ? (decoded['model'] as String).trim()
          : models.first;
      return OpenRouterCompletion(
        content: contentText,
        modelUsed: modelUsed,
      );
    } catch (e) {
      if (e is OpenRouterException) rethrow;
      throw const OpenRouterException(
        kind: OpenRouterErrorKind.invalidResponse,
        message: 'OpenRouter returned an unexpected response format.',
      );
    }
  }

  /// Fetches live free vision models from `GET https://openrouter.ai/api/v1/models`
  /// filtered to `pricing.prompt == "0"` and `image` input modality.
  /// Always includes `openrouter/free` pinned first.
  Future<List<OpenRouterModelOption>> fetchFreeVisionModels() async {
    final http.Response response;
    try {
      response = await _httpClient
          .get(_modelsUri, headers: _buildHeaders())
          .timeout(timeout);
    } on TimeoutException {
      throw const OpenRouterException(
        kind: OpenRouterErrorKind.timeout,
        message: 'Timed out while loading free vision models.',
      );
    } on SocketException {
      throw const OpenRouterException(
        kind: OpenRouterErrorKind.network,
        message: 'You appear to be offline. Connect to browse live OpenRouter models.',
      );
    } on http.ClientException {
      throw const OpenRouterException(
        kind: OpenRouterErrorKind.network,
        message: 'Could not reach OpenRouter models catalog.',
      );
    }

    _throwIfHttpError(response);

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['data'] is! List) {
        throw const FormatException('Missing data list');
      }
      final rawModels = decoded['data'] as List;
      final options = <OpenRouterModelOption>[];

      for (final item in rawModels) {
        if (item is! Map<String, dynamic>) continue;
        final id = (item['id'] as String?)?.trim() ?? '';
        if (id.isEmpty || id == defaultModelSlug) continue;

        if (!_isFreeModel(item) || !_supportsImageInput(item)) {
          continue;
        }

        final name = (item['name'] as String?)?.trim();
        final contextLen = item['context_length'] is num
            ? (item['context_length'] as num).toInt()
            : null;
        final desc = (item['description'] as String?)?.trim();

        options.add(
          OpenRouterModelOption(
            id: id,
            name: (name != null && name.isNotEmpty) ? name : id,
            contextLength: contextLen,
            description: desc,
          ),
        );
      }

      options.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

      return [
        const OpenRouterModelOption(
          id: defaultModelSlug,
          name: 'OpenRouter Free Auto-Router (Recommended)',
          description:
              'Automatically detects plant photos and routes to an available free vision model.',
          isAutoRouter: true,
        ),
        ...options,
      ];
    } catch (e) {
      if (e is OpenRouterException) rethrow;
      throw const OpenRouterException(
        kind: OpenRouterErrorKind.invalidResponse,
        message: 'Could not parse OpenRouter model catalog.',
      );
    }
  }

  /// Validates the configured (or provided) OpenRouter API key via `/api/v1/auth/key`.
  Future<OpenRouterConnectionResult> testConnection({
    String? apiKeyOverride,
  }) async {
    final config = await loadConfig();
    final apiKey = (apiKeyOverride ?? config.apiKey ?? '').trim();
    if (apiKey.isEmpty) {
      return const OpenRouterConnectionResult(
        ok: false,
        message: 'Enter an OpenRouter API key first.',
      );
    }

    try {
      final response = await _httpClient
          .get(_authKeyUri, headers: _buildHeaders(apiKey: apiKey))
          .timeout(timeout);

      if (response.statusCode == 401 || response.statusCode == 403) {
        return const OpenRouterConnectionResult(
          ok: false,
          message: 'Invalid API key (401). Double-check your key from openrouter.ai.',
        );
      }
      if (response.statusCode == 429) {
        return const OpenRouterConnectionResult(
          ok: false,
          message: 'OpenRouter rate limit reached (429). Wait a moment and retry.',
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return OpenRouterConnectionResult(
          ok: false,
          message: 'OpenRouter returned HTTP ${response.statusCode}.',
        );
      }

      String? label;
      bool? isFreeTier;
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> &&
            decoded['data'] is Map<String, dynamic>) {
          final data = decoded['data'] as Map<String, dynamic>;
          final rawLabel = data['label'];
          if (rawLabel is String && rawLabel.trim().isNotEmpty) {
            label = rawLabel.trim();
          }
          if (data['is_free_tier'] is bool) {
            isFreeTier = data['is_free_tier'] as bool;
          }
        }
      } catch (_) {
        // Non-fatal: HTTP 200 already confirmed the key works.
      }

      final tierNote = isFreeTier == true ? ' (Free tier)' : '';
      final labelNote = label != null ? ' • $label' : '';
      return OpenRouterConnectionResult(
        ok: true,
        message: 'Connected to OpenRouter$tierNote$labelNote',
        keyLabel: label,
        isFreeTier: isFreeTier,
      );
    } on TimeoutException {
      return const OpenRouterConnectionResult(
        ok: false,
        message: 'Connection timed out. Check your internet connection.',
      );
    } on SocketException {
      return const OpenRouterConnectionResult(
        ok: false,
        message: 'Offline: cannot reach openrouter.ai right now.',
      );
    } on http.ClientException {
      return const OpenRouterConnectionResult(
        ok: false,
        message: 'Network error while reaching openrouter.ai.',
      );
    }
  }

  void _throwIfHttpError(http.Response response) {
    final code = response.statusCode;
    if (code >= 200 && code < 300) return;

    if (code == 401 || code == 403) {
      throw OpenRouterException(
        kind: OpenRouterErrorKind.unauthorized,
        statusCode: code,
        message:
            'OpenRouter API key was rejected ($code). Verify your key in Settings.',
      );
    }
    if (code == 429) {
      throw OpenRouterException(
        kind: OpenRouterErrorKind.rateLimited,
        statusCode: code,
        message:
            'Free vision model is temporarily rate-limited (429). Try again shortly or use the offline matcher.',
      );
    }
    throw OpenRouterException(
      kind: OpenRouterErrorKind.serverError,
      statusCode: code,
      message: 'OpenRouter service error (HTTP $code).',
    );
  }

  static bool _isFreeModel(Map<String, dynamic> modelJson) {
    final pricing = modelJson['pricing'];
    if (pricing is! Map<String, dynamic>) return false;
    final promptPrice = pricing['prompt'];
    if (promptPrice == null) return false;
    if (promptPrice is num) return promptPrice == 0;
    if (promptPrice is String) {
      final parsed = double.tryParse(promptPrice.trim());
      return parsed != null && parsed == 0.0;
    }
    return false;
  }

  static bool _supportsImageInput(Map<String, dynamic> modelJson) {
    final arch = modelJson['architecture'];
    if (arch is! Map<String, dynamic>) return false;

    final inputModalities = arch['input_modalities'];
    if (inputModalities is List) {
      if (inputModalities.any(
        (m) => m is String && m.toLowerCase() == 'image',
      )) {
        return true;
      }
    }

    final modality = arch['modality'];
    if (modality is String) {
      final lower = modality.toLowerCase();
      final inputPart = lower.contains('->') ? lower.split('->').first : lower;
      if (inputPart.contains('image')) {
        return true;
      }
    }
    return false;
  }

  static String _extractMessageText(Object? rawContent) {
    if (rawContent is String) {
      return rawContent.trim();
    }
    if (rawContent is List) {
      final buffer = StringBuffer();
      for (final part in rawContent) {
        if (part is Map<String, dynamic> &&
            part['type'] == 'text' &&
            part['text'] is String) {
          buffer.write(part['text']);
        }
      }
      return buffer.toString().trim();
    }
    return '';
  }
}
