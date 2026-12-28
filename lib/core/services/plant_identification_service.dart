import 'dart:convert';
import 'dart:typed_data';

import 'package:leafia/core/services/openrouter_service.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/seed/plant_encyclopedia.dart';

/// Indicates whether identification candidates came from OpenRouter Vision AI
/// or Leafia's built-in 100% offline encyclopedia matcher.
enum PlantIdentificationSource { openRouterAi, offlineMatcher }

/// Guided visual leaf-shape attributes for offline plant identification.
enum LeafShapeFilter {
  fenestratedSplit('Split / Holes'),
  heartShaped('Heart / Arrow'),
  lanceSword('Long / Sword'),
  ovalRounded('Oval / Rounded'),
  featherFrond('Frond / Fern'),
  succulentFleshy('Thick / Succulent');

  const LeafShapeFilter(this.label);
  final String label;
}

/// Guided foliage color / patterning attributes for offline identification.
enum VariegationFilter {
  solidGreen('Solid Green'),
  variegatedPatterned('Variegated / Striped'),
  colorfulRedPink('Pink / Red / Purple');

  const VariegationFilter(this.label);
  final String label;
}

/// Guided growth-habit attributes for offline identification.
enum GrowthHabitFilter {
  trailingClimbing('Trailing / Vining'),
  uprightRosette('Upright / Rosette'),
  treeCane('Tree / Cane'),
  bushyClumping('Bushy / Clumping');

  const GrowthHabitFilter(this.label);
  final String label;
}

/// Visual filter query passed into [PlantIdentificationService.identifyOffline].
class OfflineVisualAttributes {
  const OfflineVisualAttributes({
    this.leafShape,
    this.variegation,
    this.growthHabit,
    this.query = '',
  });

  final LeafShapeFilter? leafShape;
  final VariegationFilter? variegation;
  final GrowthHabitFilter? growthHabit;
  final String query;

  bool get isEmpty =>
      leafShape == null &&
      variegation == null &&
      growthHabit == null &&
      query.trim().isEmpty;

  OfflineVisualAttributes copyWith({
    LeafShapeFilter? leafShape,
    bool clearLeafShape = false,
    VariegationFilter? variegation,
    bool clearVariegation = false,
    GrowthHabitFilter? growthHabit,
    bool clearGrowthHabit = false,
    String? query,
  }) {
    return OfflineVisualAttributes(
      leafShape: clearLeafShape ? null : (leafShape ?? this.leafShape),
      variegation: clearVariegation ? null : (variegation ?? this.variegation),
      growthHabit: clearGrowthHabit ? null : (growthHabit ?? this.growthHabit),
      query: query ?? this.query,
    );
  }
}

/// Single ranked identification candidate returned by AI or offline matching.
class PlantIdentificationCandidate {
  const PlantIdentificationCandidate({
    required this.commonName,
    required this.speciesName,
    required this.family,
    required this.origin,
    required this.confidencePercent,
    required this.lightLevel,
    required this.wateringDays,
    required this.wateringMethod,
    required this.recommendedSoilMix,
    required this.careSummary,
    required this.toxicity,
    this.encyclopediaMatch,
    this.reasoning,
  });

  final String commonName;
  final String speciesName;
  final String family;
  final String origin;
  final int confidencePercent;
  final LightLevel lightLevel;
  final int wateringDays;
  final WateringMethod wateringMethod;
  final String recommendedSoilMix;
  final String careSummary;
  final PlantToxicityProfile toxicity;
  final PlantEncyclopediaEntry? encyclopediaMatch;
  final String? reasoning;

  /// Builds a candidate directly from an offline [PlantEncyclopediaEntry].
  factory PlantIdentificationCandidate.fromEncyclopedia(
    PlantEncyclopediaEntry entry, {
    required int confidencePercent,
    String? reasoning,
  }) {
    return PlantIdentificationCandidate(
      commonName: entry.commonName,
      speciesName: entry.speciesName,
      family: entry.family,
      origin: entry.origin,
      confidencePercent: confidencePercent.clamp(1, 100),
      lightLevel: entry.recommendedLight,
      wateringDays: entry.defaultWateringDays,
      wateringMethod: entry.defaultWateringMethod,
      recommendedSoilMix: entry.recommendedSoilMixType,
      careSummary: entry.careTip,
      toxicity: entry.toxicity,
      encyclopediaMatch: entry,
      reasoning: reasoning,
    );
  }
}

/// Identification outcome returned by [PlantIdentificationService].
class PlantIdentificationResult {
  const PlantIdentificationResult({
    required this.candidates,
    required this.source,
    this.modelUsed,
    this.fallbackReason,
  });

  final List<PlantIdentificationCandidate> candidates;
  final PlantIdentificationSource source;
  final String? modelUsed;
  final String? fallbackReason;

  bool get isFromAi => source == PlantIdentificationSource.openRouterAi;
}

/// Hybrid plant identification engine:
/// 1. Uses OpenRouter Vision (`openrouter/free` or custom `:free` slug with
///    fallback) when an API key is configured, enriching results against the
///    local 90+ Plant Encyclopedia.
/// 2. Degrades cleanly to the built-in offline visual attribute matcher when
///    offline, unconfigured, or rate-limited.
class PlantIdentificationService {
  PlantIdentificationService({required this.openRouterService});

  final OpenRouterService openRouterService;

  static const String _systemPrompt = '''
You are Leafia's expert indoor & veranda houseplant botanist.
Identify the potted houseplant shown in the user's photo.
Return ONLY valid JSON (no prose before or after) matching this exact schema:
{
  "candidates": [
    {
      "common_name": "Monstera Deliciosa",
      "species_name": "Monstera deliciosa",
      "family": "Araceae",
      "origin": "Southern Mexico to Panama",
      "confidence_percent": 92,
      "light_level": "brightIndirect",
      "watering_days": 7,
      "watering_method": "topWater",
      "recommended_soil_mix": "Chunky Aroid Mix",
      "care_summary": "Allow top 2 inches to dry between deep waterings.",
      "reasoning": "Large glossy fenestrated heart-shaped leaves on thick petioles.",
      "toxicity": {
        "cats": "toxic",
        "dogs": "toxic",
        "humans": "mildIrritant",
        "compound": "Insoluble calcium oxalate crystals",
        "symptoms": "Oral burning, drooling, vomiting if chewed.",
        "safety_tip": "Keep out of reach of chewing pets."
      }
    }
  ]
}
Rules:
- Provide 1 to 3 candidates ranked highest confidence first (confidence_percent 1..100).
- light_level must be one of: low, mediumIndirect, brightIndirect, partialDirect.
- watering_method must be one of: topWater, bottomWater, mistOnly.
- toxicity.cats, toxicity.dogs, toxicity.humans must each be one of: safe, mildIrritant, toxic.
''';

  /// Identifies a plant photo via OpenRouter Vision AI and enriches candidates
  /// against Leafia's offline Encyclopedia. Falls back gracefully on missing
  /// API key, 401/429 errors, timeouts, or offline state.
  Future<PlantIdentificationResult> identifyFromPhoto({
    required Uint8List imageBytes,
    String? userHint,
  }) async {
    final hint = (userHint ?? '').trim();
    final userPrompt = hint.isEmpty
        ? 'Identify this indoor or veranda houseplant and provide the top 3 likely matches with care and pet toxicity.'
        : 'Identify this indoor or veranda houseplant (user note: "$hint") and provide the top 3 likely matches with care and pet toxicity.';

    try {
      final completion = await openRouterService.chatCompletion(
        systemPrompt: _systemPrompt,
        userPrompt: userPrompt,
        imageBytes: imageBytes,
        temperature: 0.15,
        maxTokens: 1100,
      );

      final parsed = parseAiCandidates(completion.content);
      if (parsed.isEmpty) {
        return PlantIdentificationResult(
          candidates: identifyOffline(
            OfflineVisualAttributes(query: hint),
            limit: 6,
          ),
          source: PlantIdentificationSource.offlineMatcher,
          fallbackReason:
              'Vision model could not extract structured plant matches. Try the offline visual matcher below.',
        );
      }

      return PlantIdentificationResult(
        candidates: parsed.take(3).toList(),
        source: PlantIdentificationSource.openRouterAi,
        modelUsed: completion.modelUsed,
      );
    } on OpenRouterException catch (e) {
      return PlantIdentificationResult(
        candidates: identifyOffline(
          OfflineVisualAttributes(query: hint),
          limit: 6,
        ),
        source: PlantIdentificationSource.offlineMatcher,
        fallbackReason: e.message,
      );
    } catch (_) {
      return PlantIdentificationResult(
        candidates: identifyOffline(
          OfflineVisualAttributes(query: hint),
          limit: 6,
        ),
        source: PlantIdentificationSource.offlineMatcher,
        fallbackReason:
            'Could not complete cloud identification. Use the offline visual matcher below.',
      );
    }
  }

  /// Parses structured JSON output from an OpenRouter vision completion and
  /// enriches each candidate against [PlantEncyclopedia].
  static List<PlantIdentificationCandidate> parseAiCandidates(String rawText) {
    final jsonString = _extractJsonObject(rawText);
    if (jsonString == null) return const [];

    final dynamic decoded;
    try {
      decoded = jsonDecode(jsonString);
    } catch (_) {
      return const [];
    }

    final List<dynamic> rawList;
    if (decoded is Map<String, dynamic> && decoded['candidates'] is List) {
      rawList = decoded['candidates'] as List<dynamic>;
    } else if (decoded is List) {
      rawList = decoded;
    } else {
      return const [];
    }

    final results = <PlantIdentificationCandidate>[];
    for (final item in rawList) {
      if (item is! Map<String, dynamic>) continue;
      final commonName = (item['common_name'] as String?)?.trim() ?? '';
      final speciesName = (item['species_name'] as String?)?.trim() ?? '';
      if (commonName.isEmpty && speciesName.isEmpty) continue;

      final resolvedCommon = commonName.isNotEmpty ? commonName : speciesName;
      final resolvedSpecies = speciesName.isNotEmpty ? speciesName : commonName;

      // Cross-reference against local 90+ Encyclopedia for verified care/toxicity.
      final localMatch = PlantEncyclopedia.findMatch(
        speciesName: resolvedSpecies,
        commonName: resolvedCommon,
      );

      final rawConfidence = item['confidence_percent'];
      final confidence = rawConfidence is num
          ? rawConfidence.round().clamp(1, 100)
          : 75;

      final family = _nonEmptyOr(
        item['family'] as String?,
        localMatch?.family ?? 'Indoor Houseplant',
      );
      final origin = _nonEmptyOr(
        item['origin'] as String?,
        localMatch?.origin ?? 'Tropical / Indoor Cultivar',
      );
      final lightLevel =
          _parseLightLevel(item['light_level'] as String?) ??
          localMatch?.recommendedLight ??
          LightLevel.brightIndirect;
      final rawDays = item['watering_days'];
      final wateringDays = (rawDays is num && rawDays >= 1 && rawDays <= 60)
          ? rawDays.round()
          : (localMatch?.defaultWateringDays ?? 7);
      final wateringMethod =
          _parseWateringMethod(item['watering_method'] as String?) ??
          localMatch?.defaultWateringMethod ??
          WateringMethod.topWater;
      final soilMix = _nonEmptyOr(
        item['recommended_soil_mix'] as String?,
        localMatch?.recommendedSoilMixType ?? 'Well-Draining Houseplant Mix',
      );
      final careSummary = _nonEmptyOr(
        item['care_summary'] as String?,
        localMatch?.careTip ??
            'Water when top 1–2 inches of soil feel dry and keep in bright indirect light.',
      );
      final reasoning = (item['reasoning'] as String?)?.trim();

      final aiToxicity = _parseToxicity(item['toxicity']);
      // Prefer verified local Encyclopedia toxicity when available; otherwise use AI toxicity.
      final toxicity =
          localMatch?.toxicity ??
          aiToxicity ??
          PlantToxicityProfile.fallbackFromPetSafe(null);

      results.add(
        PlantIdentificationCandidate(
          commonName: localMatch?.commonName ?? resolvedCommon,
          speciesName: localMatch?.speciesName ?? resolvedSpecies,
          family: family,
          origin: origin,
          confidencePercent: confidence,
          lightLevel: lightLevel,
          wateringDays: wateringDays,
          wateringMethod: wateringMethod,
          recommendedSoilMix: soilMix,
          careSummary: careSummary,
          toxicity: toxicity,
          encyclopediaMatch: localMatch,
          reasoning: (reasoning != null && reasoning.isNotEmpty)
              ? reasoning
              : null,
        ),
      );
    }

    results.sort((a, b) => b.confidencePercent.compareTo(a.confidencePercent));
    return results;
  }

  /// 100% offline visual attribute matcher over the 90+ [PlantEncyclopedia].
  static List<PlantIdentificationCandidate> identifyOffline(
    OfflineVisualAttributes attributes, {
    int limit = 10,
  }) {
    final query = attributes.query.trim().toLowerCase();
    final activeFilterCount =
        (attributes.leafShape != null ? 1 : 0) +
        (attributes.variegation != null ? 1 : 0) +
        (attributes.growthHabit != null ? 1 : 0) +
        (query.isNotEmpty ? 1 : 0);

    // When no filter is picked yet, surface popular starter houseplants cleanly.
    if (activeFilterCount == 0) {
      return PlantEncyclopedia.all
          .take(limit)
          .map(
            (e) => PlantIdentificationCandidate.fromEncyclopedia(
              e,
              confidencePercent: 72,
              reasoning: 'Popular indoor houseplant • ${e.recommendedLight.displayName}',
            ),
          )
          .toList();
    }

    final scored = <({PlantEncyclopediaEntry entry, int score, List<String> reasons})>[];

    for (final entry in PlantEncyclopedia.all) {
      var score = 0;
      final reasons = <String>[];
      final haystack = _buildTraitHaystack(entry);

      if (query.isNotEmpty) {
        final common = entry.commonName.toLowerCase();
        final species = entry.speciesName.toLowerCase();
        if (common == query || species == query) {
          score += 55;
          reasons.add('Exact name match');
        } else if (common.contains(query) ||
            species.contains(query) ||
            entry.aliases.any((a) => a.toLowerCase().contains(query))) {
          score += 40;
          reasons.add('Matches "$query"');
        } else if (haystack.contains(query)) {
          score += 22;
          reasons.add('Trait mentions "$query"');
        }
      }

      if (attributes.leafShape != null) {
        if (_matchesLeafShape(entry, haystack, attributes.leafShape!)) {
          score += 34;
          reasons.add(attributes.leafShape!.label);
        }
      }

      if (attributes.variegation != null) {
        if (_matchesVariegation(entry, haystack, attributes.variegation!)) {
          score += 28;
          reasons.add(attributes.variegation!.label);
        }
      }

      if (attributes.growthHabit != null) {
        if (_matchesGrowthHabit(entry, haystack, attributes.growthHabit!)) {
          score += 30;
          reasons.add(attributes.growthHabit!.label);
        }
      }

      if (score > 0) {
        scored.add((entry: entry, score: score, reasons: reasons));
      }
    }

    scored.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      if (cmp != 0) return cmp;
      return a.entry.commonName.compareTo(b.entry.commonName);
    });

    final maxPossible =
        (attributes.leafShape != null ? 34 : 0) +
        (attributes.variegation != null ? 28 : 0) +
        (attributes.growthHabit != null ? 30 : 0) +
        (query.isNotEmpty ? 45 : 0);

    return scored.take(limit).map((item) {
      final ratio = maxPossible > 0
          ? (item.score / maxPossible).clamp(0.25, 0.96)
          : 0.65;
      final confidence = (ratio * 100).round().clamp(35, 96);
      return PlantIdentificationCandidate.fromEncyclopedia(
        item.entry,
        confidencePercent: confidence,
        reasoning: item.reasons.isEmpty
            ? 'Offline encyclopedia match'
            : 'Matched: ${item.reasons.join(' • ')}',
      );
    }).toList();
  }

  static String _buildTraitHaystack(PlantEncyclopediaEntry e) {
    return [
      e.speciesKey,
      e.commonName,
      e.speciesName,
      e.family,
      e.genus,
      e.recommendedSoilMixType,
      e.careTip,
      ...e.aliases,
      ...e.propagationMethods,
    ].join(' ').toLowerCase();
  }

  static bool _matchesLeafShape(
    PlantEncyclopediaEntry e,
    String haystack,
    LeafShapeFilter shape,
  ) {
    return switch (shape) {
      LeafShapeFilter.fenestratedSplit =>
        _containsAny(haystack, const [
          'monstera',
          'rhaphidophora',
          'fenestrat',
          'swiss cheese',
          'split',
          'alocasia',
          'thaumatophyllum',
          'bird of paradise',
          'strelitzia',
        ]),
      LeafShapeFilter.heartShaped =>
        _containsAny(haystack, const [
          'pothos',
          'epipremnum',
          'scindapsus',
          'philodendron',
          'syngonium',
          'anthurium',
          'ceropegia',
          'heart',
          'arrowhead',
          'hoya kerrii',
          'sweetheart',
        ]),
      LeafShapeFilter.lanceSword =>
        _containsAny(haystack, const [
          'snake',
          'dracaena',
          'sansevieria',
          'spider',
          'chlorophytum',
          'peace lily',
          'spathiphyllum',
          'cast iron',
          'aspidistra',
          'aglaonema',
          'yucca',
          'bromeliad',
          'orchid',
          'zamioculcas',
          'zz plant',
        ]),
      LeafShapeFilter.ovalRounded =>
        _containsAny(haystack, const [
          'pilea',
          'peperomia',
          'ficus',
          'rubber',
          'fiddle',
          'calathea',
          'goeppertia',
          'maranta',
          'ctenanthe',
          'stromanthe',
          'hoya',
          'begonia',
          'fittonia',
          'african violet',
          'oxalis',
          'money tree',
          'pachira',
        ]),
      LeafShapeFilter.featherFrond =>
        _containsAny(haystack, const [
          'fern',
          'nephrolepis',
          'adiantum',
          'asplenium',
          'platycerium',
          'palm',
          'chamaedorea',
          'dypsis',
          'howea',
          'asparagus',
          'rosemary',
          'mimosa',
        ]),
      LeafShapeFilter.succulentFleshy =>
        _containsAny(haystack, const [
          'succulent',
          'cactus',
          'crassula',
          'jade',
          'aloe',
          'haworthia',
          'echeveria',
          'sedum',
          'burro',
          'kalanchoe',
          'euphorbia',
          'schlumbergera',
          'curio',
          'string of pearls',
          'string of bananas',
          'portulacaria',
          'zamioculcas',
        ]),
    };
  }

  static bool _matchesVariegation(
    PlantEncyclopediaEntry e,
    String haystack,
    VariegationFilter filter,
  ) {
    final isColorful = _containsAny(haystack, const [
      'pink',
      'red',
      'purple',
      'burgundy',
      'tricolor',
      'triostar',
      'polka dot',
      'hypoestes',
      'fittonia',
      'nerve',
      'tradescantia',
      'oxalis',
      'croton',
      'codiaeum',
      'begonia rex',
      'coleus',
      'anthurium',
      'bromeliad',
      'caladium',
      'maranta',
    ]);
    final isVariegated = _containsAny(haystack, const [
      'variegat',
      'marble',
      'satin',
      'silver',
      'zebra',
      'stripe',
      'calathea',
      'goeppertia',
      'maranta',
      'ctenanthe',
      'dieffenbachia',
      'aglaonema',
      'scindapsus',
      'spider',
      'snake',
      'sansevieria',
      'syngonium',
      'n\'joy',
      'golden',
      'peperomia argyreia',
      'watermelon',
    ]);

    return switch (filter) {
      VariegationFilter.colorfulRedPink => isColorful,
      VariegationFilter.variegatedPatterned => isVariegated || isColorful,
      VariegationFilter.solidGreen => !isColorful,
    };
  }

  static bool _matchesGrowthHabit(
    PlantEncyclopediaEntry e,
    String haystack,
    GrowthHabitFilter habit,
  ) {
    return switch (habit) {
      GrowthHabitFilter.trailingClimbing =>
        _containsAny(haystack, const [
          'trail',
          'vine',
          'vining',
          'climb',
          'hanging',
          'pothos',
          'epipremnum',
          'scindapsus',
          'hedera',
          'ivy',
          'string of',
          'ceropegia',
          'curio',
          'hoya',
          'tradescantia',
          'philodendron hederaceum',
          'monstera adansonii',
          'rhaphidophora',
          'burro',
          'lipstick',
          'dischidia',
        ]),
      GrowthHabitFilter.treeCane =>
        _containsAny(haystack, const [
          'tree',
          'cane',
          'ficus',
          'fiddle',
          'rubber',
          'dracaena',
          'yucca',
          'pachira',
          'money tree',
          'schefflera',
          'palm',
          'chamaedorea',
          'howea',
          'dypsis',
          'citrus',
          'olive',
          'croton',
          'jade',
          'crassula',
        ]),
      GrowthHabitFilter.uprightRosette =>
        _containsAny(haystack, const [
          'snake',
          'sansevieria',
          'aloe',
          'haworthia',
          'echeveria',
          'bromeliad',
          'alocasia',
          'anthurium',
          'peace lily',
          'cast iron',
          'zz plant',
          'zamioculcas',
          'african violet',
          'bird\'s nest',
          'orchid',
          'monstera deliciosa',
        ]),
      GrowthHabitFilter.bushyClumping =>
        _containsAny(haystack, const [
          'fern',
          'calathea',
          'goeppertia',
          'maranta',
          'peperomia',
          'pilea',
          'fittonia',
          'hypoestes',
          'begonia',
          'coleus',
          'aglaonema',
          'dieffenbachia',
          'spider',
          'basil',
          'mint',
          'rosemary',
          'oxalis',
        ]),
    };
  }

  static bool _containsAny(String haystack, List<String> needles) {
    for (final needle in needles) {
      if (haystack.contains(needle)) return true;
    }
    return false;
  }

  static String? _extractJsonObject(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    // Strip markdown ```json ... ``` code fences when present.
    final fenceMatch = RegExp(
      r'```(?:json)?\s*([\s\S]*?)```',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (fenceMatch != null) {
      trimmed = fenceMatch.group(1)?.trim() ?? trimmed;
    }

    final firstBrace = trimmed.indexOf('{');
    final lastBrace = trimmed.lastIndexOf('}');
    if (firstBrace >= 0 && lastBrace > firstBrace) {
      return trimmed.substring(firstBrace, lastBrace + 1);
    }

    final firstBracket = trimmed.indexOf('[');
    final lastBracket = trimmed.lastIndexOf(']');
    if (firstBracket >= 0 && lastBracket > firstBracket) {
      return trimmed.substring(firstBracket, lastBracket + 1);
    }
    return null;
  }

  static String _nonEmptyOr(String? candidate, String fallback) {
    final trimmed = candidate?.trim() ?? '';
    return trimmed.isNotEmpty ? trimmed : fallback;
  }

  static LightLevel? _parseLightLevel(String? raw) {
    final value = raw?.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]'), '');
    return switch (value) {
      'low' || 'lowlight' => LightLevel.low,
      'mediumindirect' || 'medium' => LightLevel.mediumIndirect,
      'brightindirect' || 'bright' => LightLevel.brightIndirect,
      'partialdirect' || 'direct' || 'fullsun' => LightLevel.partialDirect,
      _ => null,
    };
  }

  static WateringMethod? _parseWateringMethod(String? raw) {
    final value = raw?.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]'), '');
    return switch (value) {
      'topwater' || 'top' => WateringMethod.topWater,
      'bottomwater' || 'bottom' => WateringMethod.bottomWater,
      'mistonly' || 'mist' => WateringMethod.mistOnly,
      _ => null,
    };
  }

  static ToxicityLevel? _parseToxicityLevel(String? raw) {
    final value = raw?.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]'), '');
    return switch (value) {
      'safe' || 'nontoxic' || 'none' => ToxicityLevel.safe,
      'mildirritant' || 'mild' || 'irritant' => ToxicityLevel.mildIrritant,
      'toxic' || 'poisonous' || 'severe' => ToxicityLevel.toxic,
      _ => null,
    };
  }

  static PlantToxicityProfile? _parseToxicity(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final cats = _parseToxicityLevel(raw['cats'] as String?);
    final dogs = _parseToxicityLevel(raw['dogs'] as String?);
    final humans = _parseToxicityLevel(raw['humans'] as String?);
    if (cats == null && dogs == null && humans == null) return null;

    return PlantToxicityProfile(
      cats: cats ?? ToxicityLevel.mildIrritant,
      dogs: dogs ?? ToxicityLevel.mildIrritant,
      humans: humans ?? ToxicityLevel.safe,
      toxinCompound: _nonEmptyOr(
        raw['compound'] as String?,
        'See botanical reference',
      ),
      symptoms: _nonEmptyOr(
        raw['symptoms'] as String?,
        'May cause oral or stomach irritation if ingested.',
      ),
      safetyTip: _nonEmptyOr(
        raw['safety_tip'] as String?,
        'Verify placement if pets or small children share the room.',
      ),
    );
  }
}
