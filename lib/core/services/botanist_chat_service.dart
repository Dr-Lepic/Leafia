import 'package:leafia/core/services/openrouter_service.dart';
import 'package:leafia/core/services/plant_doctor_service.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/seed/plant_encyclopedia.dart';

/// Single chat turn exchanged with Leafia's context-aware AI Botanist
/// ("Dr. Flora").
class BotanistChatMessage {
  const BotanistChatMessage({
    required this.role,
    required this.content,
    required this.timestamp,
    this.modelUsed,
    this.isOfflineFallback = false,
  });

  static const String roleUser = 'user';
  static const String roleAssistant = 'assistant';

  /// Either `'user'` or `'assistant'`.
  final String role;
  final String content;
  final DateTime timestamp;
  final String? modelUsed;
  final bool isOfflineFallback;

  bool get isUser => role == roleUser;
  bool get isAssistant => role == roleAssistant;
}

/// Context-aware AI Botanist Q&A service ("Dr. Flora"):
/// - Calls [OpenRouterService.chatCompletion] injecting real Drift plant
///   context ([PlantDoctorContext]) and recent conversation history.
/// - Degrades cleanly to deterministic, botanically useful offline guidance
///   grounded in [PlantEncyclopedia], [PlantDoctorService.offlineLibrary], and
///   [PlantDoctorContext] whenever offline, unconfigured, or rate-limited.
class BotanistChatService {
  BotanistChatService({
    required this.openRouterService,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final OpenRouterService openRouterService;
  final DateTime Function() _clock;

  static const int _maxHistoryTurns = 8;

  static const String _baseSystemPrompt = '''
You are Dr. Flora, Leafia's friendly, practical indoor and veranda houseplant botanist.
Guidelines:
- Give clear, concise, actionable houseplant care advice tailored to potted indoor/veranda plants.
- When a Plant Passport & Care Context block is provided, reference the plant's actual species, pot material, drainage, soil mix, light/Lux, recent care, "Still Damp" snoozes, and active diagnoses.
- Call out pet toxicity clearly whenever relevant.
- Keep responses focused (short paragraphs or crisp bullet points) and never fabricate measurements that were not provided.
''';

  /// Sends a user [question] along with optional conversation [history] and
  /// [plantContext] to OpenRouter, returning an assistant [BotanistChatMessage].
  ///
  /// Automatically falls back to deterministic offline botanist guidance when
  /// the API key is missing, rate-limited (`429`), unauthorized (`401`),
  /// timed out, or offline.
  Future<BotanistChatMessage> ask({
    required String question,
    List<BotanistChatMessage> history = const [],
    PlantDoctorContext? plantContext,
  }) async {
    final trimmedQuestion = question.trim();
    if (trimmedQuestion.isEmpty) {
      return BotanistChatMessage(
        role: BotanistChatMessage.roleAssistant,
        content:
            'Ask me anything about watering, light, soil mixes, pests, propagation, or pet safety for your houseplants.',
        timestamp: _clock(),
        isOfflineFallback: true,
      );
    }

    final systemPrompt = buildSystemPrompt(plantContext: plantContext);
    final userPrompt = buildUserPrompt(
      question: trimmedQuestion,
      history: history,
    );

    try {
      final completion = await openRouterService.chatCompletion(
        systemPrompt: systemPrompt,
        userPrompt: userPrompt,
        temperature: 0.35,
        maxTokens: 700,
      );

      final reply = completion.content.trim();
      if (reply.isEmpty) {
        return BotanistChatMessage(
          role: BotanistChatMessage.roleAssistant,
          content: buildOfflineReply(
            question: trimmedQuestion,
            plantContext: plantContext,
            fallbackReason: 'OpenRouter returned an empty response.',
          ),
          timestamp: _clock(),
          isOfflineFallback: true,
        );
      }

      return BotanistChatMessage(
        role: BotanistChatMessage.roleAssistant,
        content: reply,
        timestamp: _clock(),
        modelUsed: completion.modelUsed,
        isOfflineFallback: false,
      );
    } on OpenRouterException catch (e) {
      return BotanistChatMessage(
        role: BotanistChatMessage.roleAssistant,
        content: buildOfflineReply(
          question: trimmedQuestion,
          plantContext: plantContext,
          fallbackReason: e.message,
        ),
        timestamp: _clock(),
        isOfflineFallback: true,
      );
    } catch (_) {
      return BotanistChatMessage(
        role: BotanistChatMessage.roleAssistant,
        content: buildOfflineReply(
          question: trimmedQuestion,
          plantContext: plantContext,
          fallbackReason: 'Unable to reach OpenRouter right now.',
        ),
        timestamp: _clock(),
        isOfflineFallback: true,
      );
    }
  }

  /// Builds the system prompt, injecting [PlantDoctorContext.toPromptSummary]
  /// whenever a scoped plant is active.
  static String buildSystemPrompt({PlantDoctorContext? plantContext}) {
    final contextSummary = plantContext?.toPromptSummary() ?? '';
    if (contextSummary.isEmpty) {
      return _baseSystemPrompt.trim();
    }
    return '''
${_baseSystemPrompt.trim()}

Active Plant Passport & Care Context:
$contextSummary
''';
  }

  /// Formats recent conversation [history] plus the latest [question] into the
  /// user prompt sent to [OpenRouterService.chatCompletion].
  static String buildUserPrompt({
    required String question,
    List<BotanistChatMessage> history = const [],
  }) {
    final recent = history
        .where((m) => m.content.trim().isNotEmpty)
        .toList();
    if (recent.isEmpty) {
      return question.trim();
    }

    final sliced = recent.length > _maxHistoryTurns
        ? recent.sublist(recent.length - _maxHistoryTurns)
        : recent;

    final buffer = StringBuffer('Recent conversation:\n');
    for (final msg in sliced) {
      final speaker = msg.isUser ? 'User' : 'Dr. Flora';
      buffer.writeln('$speaker: ${msg.content.trim()}');
    }
    buffer.writeln('\nLatest question:\n${question.trim()}');
    return buffer.toString().trim();
  }

  /// Deterministic 100% offline botanical advice generator used when OpenRouter
  /// is unconfigured, offline, or rate-limited.
  static String buildOfflineReply({
    required String question,
    PlantDoctorContext? plantContext,
    String? fallbackReason,
  }) {
    final lower = question.toLowerCase();
    final encyclopediaEntry = _resolveEncyclopediaEntry(
      question: question,
      plantContext: plantContext,
    );

    final sections = <String>[];

    // Header indicating offline mode clearly without sounding broken.
    final reasonNote = (fallbackReason ?? '').trim();
    if (reasonNote.isNotEmpty) {
      sections.add('Offline Dr. Flora guide ($reasonNote)');
    } else {
      sections.add('Offline Dr. Flora guide');
    }

    // Plant passport awareness banner when scoped to a real plant.
    if (plantContext != null && plantContext.hasContext) {
      final notes = <String>['For ${plantContext.displayLabel}:'];
      if (plantContext.hasDrainage == false) {
        notes.add(
          '• Heads-up: this pot has no drainage hole, so water sparingly and consider repotting into a pot with drainage.',
        );
      }
      if (plantContext.stillDampCount >= 2) {
        notes.add(
          '• Your care logs show ${plantContext.stillDampCount} recent "Still Damp" snoozes—hold off watering until the top 2 inches dry out and consider brighter light or chunkier soil.',
        );
      }
      if (plantContext.activeDiagnosesSummary != null &&
          plantContext.activeDiagnosesSummary!.trim().isNotEmpty) {
        notes.add(
          '• Active health note: ${plantContext.activeDiagnosesSummary!.trim()}.',
        );
      }
      if (notes.length > 1) {
        sections.add(notes.join('\n'));
      }
    }

    // Intent-specific botanical answers (word-boundary regexes prevent false
    // substring hits such as "ate" inside "water" or "propagate").
    if (_toxicityIntentPattern.hasMatch(lower)) {
      sections.add(
        _buildToxicityAdvice(
          entry: encyclopediaEntry,
          plantContext: plantContext,
        ),
      );
    } else if (_propagationIntentPattern.hasMatch(lower)) {
      sections.add(
        _buildPropagationAdvice(
          entry: encyclopediaEntry,
          plantContext: plantContext,
        ),
      );
    } else if (_soilPotIntentPattern.hasMatch(lower)) {
      sections.add(
        _buildSoilAndPotAdvice(
          entry: encyclopediaEntry,
          plantContext: plantContext,
        ),
      );
    } else if (_lightIntentPattern.hasMatch(lower)) {
      sections.add(
        _buildLightAdvice(
          entry: encyclopediaEntry,
          plantContext: plantContext,
        ),
      );
    } else if (_symptomIntentPattern.hasMatch(lower)) {
      sections.add(
        _buildSymptomAdvice(
          question: question,
          entry: encyclopediaEntry,
          plantContext: plantContext,
        ),
      );
    } else if (_waterFeedIntentPattern.hasMatch(lower)) {
      sections.add(
        _buildWaterAndFeedingAdvice(
          question: lower,
          entry: encyclopediaEntry,
          plantContext: plantContext,
        ),
      );
    } else {
      sections.add(
        _buildGeneralAdvice(
          entry: encyclopediaEntry,
          plantContext: plantContext,
        ),
      );
    }

    return sections.join('\n\n').trim();
  }

  static PlantEncyclopediaEntry? _resolveEncyclopediaEntry({
    required String question,
    PlantDoctorContext? plantContext,
  }) {
    if (plantContext != null) {
      final matched = PlantEncyclopedia.findMatch(
        speciesName: plantContext.speciesName ?? '',
        commonName: plantContext.nickname ?? '',
      );
      if (matched != null) return matched;
    }

    final lower = question.toLowerCase();
    for (final entry in PlantEncyclopedia.all) {
      if (lower.contains(entry.commonName.toLowerCase()) ||
          lower.contains(entry.speciesName.toLowerCase()) ||
          entry.aliases.any(
            (alias) => alias.length >= 4 && lower.contains(alias.toLowerCase()),
          )) {
        return entry;
      }
    }
    return null;
  }

  static String _buildToxicityAdvice({
    PlantEncyclopediaEntry? entry,
    PlantDoctorContext? plantContext,
  }) {
    if (entry != null) {
      final t = entry.toxicity;
      return 'Pet & Human Safety for ${entry.commonName} (${entry.speciesName}):\n'
          '• Cats: ${t.cats.displayName} | Dogs: ${t.dogs.displayName} | Humans: ${t.humans.displayName}\n'
          '• Compound: ${t.toxinCompound}\n'
          '• Watch for: ${t.symptoms}\n'
          '• Safety tip: ${t.safetyTip}';
    }
    final subject = plantContext?.displayLabel ?? 'this plant';
    return 'Pet Safety Check for $subject:\n'
        '• Species safety is not yet matched in the offline encyclopedia—treat unknown foliage cautiously around cats, dogs, and young children.\n'
        '• Elevate pots or use hanging planters if pets like to nibble leaves, and check the Plant Encyclopedia for verified Cats/Dogs/Humans ratings.';
  }

  static String _buildPropagationAdvice({
    PlantEncyclopediaEntry? entry,
    PlantDoctorContext? plantContext,
  }) {
    if (entry != null) {
      final methods = entry.propagationMethods.isNotEmpty
          ? entry.propagationMethods.join(', ')
          : 'Stem cuttings or division';
      return 'Propagation Guide for ${entry.commonName}:\n'
          '• Best methods: $methods\n'
          '• Use clean sterilized shears just below a healthy node (for vining/aroid species) and root in bright indirect light.\n'
          '• Refresh water every 5–7 days if water-propagating, and pot into ${entry.recommendedSoilMixType} once roots are 2+ inches long.';
    }
    final subject = plantContext?.displayLabel ?? 'most houseplants';
    return 'Propagation Tips for $subject:\n'
        '• Take a healthy stem cutting with at least 1–2 nodes and 1–2 leaves using sterilized shears.\n'
        '• Root in clean water, moist sphagnum moss, or perlite in warm bright indirect light (never harsh direct sun).\n'
        '• Pot up into an airy mix once secondary roots develop.';
  }

  static String _buildSoilAndPotAdvice({
    PlantEncyclopediaEntry? entry,
    PlantDoctorContext? plantContext,
  }) {
    final buffer = StringBuffer();
    if (entry != null) {
      buffer.writeln(
        'Soil & Potting for ${entry.commonName}:',
      );
      buffer.writeln('• Recommended mix: ${entry.recommendedSoilMixType} (ideal pH ${entry.soilPhRange.format()}).');
      buffer.writeln('• Suggested pot style: ${entry.defaultPotMaterial.displayName} with drainage.');
    } else {
      buffer.writeln('Soil & Potting Fundamentals:');
      buffer.writeln(
        '• Most indoor tropicals thrive in an aerated blend (indoor potting soil + 25–35% perlite/pumice + orchid bark).',
      );
    }

    if (plantContext?.potMaterial != null) {
      final dryingHint = switch (plantContext!.potMaterial!) {
        PotMaterial.terracotta => 'Terracotta is porous and dries faster—great for preventing root rot.',
        PotMaterial.plastic || PotMaterial.nursery => 'Plastic/nursery pots retain moisture longer—check 2 inches deep before watering.',
        PotMaterial.ceramic => 'Glazed ceramic holds moisture longer than terracotta; confirm drainage is unobstructed.',
        PotMaterial.selfWatering => 'Self-watering pots keep media steadily moist—let the reservoir empty briefly between refills.',
        PotMaterial.glass => 'Glass has no porosity and often lacks drainage—water very conservatively.',
      };
      buffer.writeln('• Your current pot (${plantContext.potMaterial!.displayName}): $dryingHint');
    }

    buffer.write('• When repotting, step up only 1–2 inches in diameter so excess wet soil does not linger around roots.');
    return buffer.toString();
  }

  static String _buildLightAdvice({
    PlantEncyclopediaEntry? entry,
    PlantDoctorContext? plantContext,
  }) {
    final buffer = StringBuffer();
    if (entry != null) {
      buffer.writeln('Light Guidance for ${entry.commonName}:');
      buffer.writeln(
        '• Ideal tier: ${entry.recommendedLight.displayName} (${entry.luxRange.format(' lux', commaFormat: true)}).',
      );
    } else {
      buffer.writeln('Indoor Light Guidance:');
      buffer.writeln(
        '• Bright Indirect (2,500–10,000 lux) suits most tropical foliage; Low Light (<500 lux) slows watering needs significantly.',
      );
    }

    if (plantContext?.measuredLux != null) {
      final lux = plantContext!.measuredLux!;
      if (entry != null) {
        if (lux < entry.luxRange.min) {
          buffer.writeln(
            '• Your space measured $lux lux, which is below ${entry.commonName}\'s ideal range—consider moving closer to a window or adding a grow light.',
          );
        } else if (lux > entry.luxRange.max) {
          buffer.writeln(
            '• Your space measured $lux lux, which is brighter than ${entry.commonName}\'s ideal range—filter midday sun with a sheer curtain to avoid leaf scorch.',
          );
        } else {
          buffer.writeln(
            '• Great fit: your space\'s measured $lux lux sits right inside ${entry.commonName}\'s ideal range.',
          );
        }
      } else {
        buffer.writeln('• Your space measured $lux lux.');
      }
    } else if (plantContext?.lightLevel != null) {
      buffer.writeln(
        '• Current space light: ${plantContext!.lightLevel!.displayName}. Use Leafia\'s Light Meter tool for an exact Lux reading.',
      );
    }

    buffer.write('• Rotate pots a quarter-turn weekly for even growth.');
    return buffer.toString();
  }

  static String _buildSymptomAdvice({
    required String question,
    PlantEncyclopediaEntry? entry,
    PlantDoctorContext? plantContext,
  }) {
    final matches = PlantDoctorService.diagnoseOffline(
      query: question,
      limit: 2,
    );
    if (matches.isEmpty) {
      return _buildGeneralAdvice(entry: entry, plantContext: plantContext);
    }

    final top = matches.first;
    final buffer = StringBuffer();
    buffer.writeln(
      'Most likely offline match: ${top.title} (${top.severity} severity)',
    );
    buffer.writeln(top.summary);
    buffer.writeln('Recommended next steps:');
    for (final step in top.treatmentSteps.take(3)) {
      buffer.writeln('• $step');
    }
    if (top.recommendQuarantine) {
      buffer.writeln('• Quarantine recommended until clear of pests/infection.');
    }
    if (matches.length > 1) {
      buffer.write('Also consider: ${matches[1].title}.');
    } else {
      buffer.write('Prevention: ${top.preventionAdvice}');
    }
    return buffer.toString().trim();
  }

  static String _buildWaterAndFeedingAdvice({
    required String question,
    PlantEncyclopediaEntry? entry,
    PlantDoctorContext? plantContext,
  }) {
    final buffer = StringBuffer();
    if (entry != null) {
      buffer.writeln('Watering & Care for ${entry.commonName}:');
      buffer.writeln(
        '• Typical cadence: about every ${entry.defaultWateringDays} days via ${entry.defaultWateringMethod.displayName}.',
      );
      buffer.writeln(
        '• Ideal humidity: ${entry.humidityRangePercent.format('%')} | Temp: ${entry.tempRangeC.format('°C')}.',
      );
      if (entry.mistingSensitive) {
        buffer.writeln(
          '• Avoid misting this species—water droplets on foliage can trigger leaf spot.',
        );
      }
      buffer.writeln('• Care tip: ${entry.careTip}');
    } else {
      buffer.writeln('Watering & Feeding Essentials:');
      buffer.writeln(
        '• Test soil 1–2 inches deep with your finger before watering; log "Still Damp" in Leafia if it is still moist so your cadence adapts automatically.',
      );
    }

    if (question.contains('fertiliz') || question.contains('feed')) {
      buffer.writeln(
        '• Fertilizing: feed at half strength every 2–4 weeks during active spring/summer growth, always onto already moist soil, and pause in winter.',
      );
    }
    if (plantContext?.recentCareSummary != null &&
        plantContext!.recentCareSummary!.trim().isNotEmpty) {
      buffer.write('• Recent care log: ${plantContext.recentCareSummary!.trim()}.');
    }
    return buffer.toString().trim();
  }

  static String _buildGeneralAdvice({
    PlantEncyclopediaEntry? entry,
    PlantDoctorContext? plantContext,
  }) {
    if (entry != null) {
      return 'Quick Care Snapshot for ${entry.commonName} (${entry.speciesName}):\n'
          '• Light: ${entry.recommendedLight.displayName} (${entry.luxRange.format(' lux', commaFormat: true)})\n'
          '• Watering: ~every ${entry.defaultWateringDays} days (${entry.defaultWateringMethod.displayName})\n'
          '• Soil mix: ${entry.recommendedSoilMixType}\n'
          '• Tip: ${entry.careTip}';
    }
    final subject = plantContext?.displayLabel ?? 'your houseplant';
    return 'Core Care Checklist for $subject:\n'
        '• Soil moisture: check 1–2 inches down before watering and never leave roots sitting in saucer water.\n'
        '• Light: match your window spot using Leafia\'s Light Meter and rotate weekly.\n'
        '• Health check: inspect leaf undersides weekly for webbing, fluff, or sticky spots, or run the offline Sick Plant Doctor.';
  }

  static final RegExp _toxicityIntentPattern = RegExp(
    r'\b(toxic|toxicity|poison\w*|pet|pets|cat|cats|dog|dogs|safe|safety|ate|eaten|chew\w*|kids|child|children)\b',
  );
  static final RegExp _propagationIntentPattern = RegExp(
    r'\b(propagat\w*|cutting\w*|node\w*|water\s+prop\w*|rooting|division|offset\w*)\b',
  );
  static final RegExp _soilPotIntentPattern = RegExp(
    r'\b(soil|mix|repot\w*|drainage|pot|pots|potting|terracotta|perlite|bark)\b',
  );
  static final RegExp _lightIntentPattern = RegExp(
    r'\b(light|lights|lighting|window\w*|lux|sun|sunlight|shade|dark|grow\s+light\w*|leggy|stretch\w*)\b',
  );
  static final RegExp _symptomIntentPattern = RegExp(
    r'\b(yellow\w*|brown\w*|spot\w*|rot|rotting|mite\w*|gnat\w*|mealy\w*|thrip\w*|scale|aphid\w*|whitefl\w*|mold\w*|mildew|pest\w*|bug\w*|web|webbing|droop\w*|wilt\w*|curl\w*|sick|dying|blister\w*|crispy|sticky)\b',
  );
  static final RegExp _waterFeedIntentPattern = RegExp(
    r'\b(water\w*|damp|dry|mist\w*|humid\w*|fertiliz\w*|feed\w*|schedule)\b',
  );
}
