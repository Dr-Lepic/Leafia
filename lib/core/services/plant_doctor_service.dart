import 'dart:convert';
import 'dart:typed_data';

import 'package:leafia/core/services/openrouter_service.dart';
import 'package:leafia/data/db/enums.dart';

/// Indicates whether a diagnosis came from OpenRouter Vision AI or Leafia's
/// built-in 100% offline diagnostic library.
enum PlantDiagnosisSource { openRouterAi, offlineLibrary }

/// Primary plant zone inspected during offline symptom triage.
enum AffectedPart {
  leaves('Leaves', [
    'Yellowing leaves',
    'Brown crispy tips/edges',
    'Dark mushy or black spots',
    'Yellow halo around spots',
    'Bleached/scorched patches',
    'White powdery coating',
    'Curling or drooping leaves',
    'Translucent blisters/bumps',
    'Silvery streaks or stippling',
    'Yellow leaves with green veins',
    'Sudden leaf drop',
    'Black sooty coating',
  ]),
  stems('Stems & Crown', [
    'Mushy or blackened stem base',
    'Leggy, stretched-out stems',
    'Soft, collapsing crown',
    'Fuzzy gray mold on stems',
    'Sticky residue on stems',
    'Wilting after recent repot',
  ]),
  soilRoots('Soil & Roots', [
    'Soil stays wet for days',
    'Sour, swampy or rotten odor',
    'Bone-dry, pulling from pot',
    'White crusty salt buildup',
    'Roots circling or escaping pot',
    'Tiny black flies on soil',
    'Fuzzy white mold on soil',
  ]),
  pestsVisible('Visible Pests', [
    'Fine webbing under leaves',
    'White cottony fluff',
    'Brown waxy bumps on stems',
    'Tiny green/black clusters',
    'Tiny white moths when shaken',
    'Tiny fast dark/yellow specks',
    'Tiny black gnats hovering',
    'Sticky honeydew drops',
  ]);

  const AffectedPart(this.displayName, this.symptomTags);

  final String displayName;
  final List<String> symptomTags;

  /// Convenience alias matching other tool filter enums.
  String get label => displayName;
}

/// Optional real Drift plant context injected into AI visual diagnosis and
/// Botanist Q&A prompts (and used to sharpen offline fallback advice).
class PlantDoctorContext {
  const PlantDoctorContext({
    this.plantId,
    this.nickname,
    this.speciesName,
    this.potMaterial,
    this.potSizeInches,
    this.hasDrainage,
    this.soilMixName,
    this.spaceName,
    this.lightLevel,
    this.measuredLux,
    this.recentCareSummary,
    this.stillDampCount = 0,
    this.activeDiagnosesSummary,
  });

  final int? plantId;
  final String? nickname;
  final String? speciesName;
  final PotMaterial? potMaterial;
  final double? potSizeInches;
  final bool? hasDrainage;
  final String? soilMixName;
  final String? spaceName;
  final LightLevel? lightLevel;
  final int? measuredLux;
  final String? recentCareSummary;
  final int stillDampCount;
  final String? activeDiagnosesSummary;

  bool get hasContext => toPromptSummary().isNotEmpty;

  /// Friendly plant name combining nickname and species when available.
  String get displayLabel {
    final nick = nickname?.trim() ?? '';
    final species = speciesName?.trim() ?? '';
    if (nick.isNotEmpty && species.isNotEmpty) {
      return '$nick ($species)';
    }
    if (nick.isNotEmpty) return nick;
    if (species.isNotEmpty) return species;
    return 'Selected plant';
  }

  /// Formats all populated Drift fields into a concise structured summary for
  /// LLM system/user prompts and offline diagnostic notes.
  String toPromptSummary() {
    final lines = <String>[];

    final nick = nickname?.trim() ?? '';
    final species = speciesName?.trim() ?? '';
    if (nick.isNotEmpty || species.isNotEmpty) {
      final plantLine = (nick.isNotEmpty && species.isNotEmpty)
          ? '$nick ($species)'
          : (nick.isNotEmpty ? nick : species);
      lines.add('Plant: $plantLine');
    }

    final potParts = <String>[];
    if (potMaterial != null) potParts.add(potMaterial!.displayName);
    if (potSizeInches != null && potSizeInches! > 0) {
      final formattedSize = potSizeInches! == potSizeInches!.roundToDouble()
          ? potSizeInches!.round().toString()
          : potSizeInches!.toStringAsFixed(1);
      potParts.add('$formattedSize in');
    }
    if (hasDrainage != null) {
      potParts.add(hasDrainage! ? 'with drainage hole' : 'NO drainage hole');
    }
    if (potParts.isNotEmpty) {
      lines.add('Pot: ${potParts.join(', ')}');
    }

    final soil = soilMixName?.trim() ?? '';
    if (soil.isNotEmpty) {
      lines.add('Soil mix: $soil');
    }

    final spaceParts = <String>[];
    final space = spaceName?.trim() ?? '';
    if (space.isNotEmpty) spaceParts.add(space);
    if (lightLevel != null) spaceParts.add(lightLevel!.displayName);
    if (measuredLux != null && measuredLux! >= 0) {
      spaceParts.add('$measuredLux lux measured');
    }
    if (spaceParts.isNotEmpty) {
      lines.add('Space & light: ${spaceParts.join(' • ')}');
    }

    final care = recentCareSummary?.trim() ?? '';
    if (care.isNotEmpty) {
      lines.add('Recent care: $care');
    }

    if (stillDampCount > 0) {
      lines.add(
        'Recent "Still Damp" watering snoozes: $stillDampCount',
      );
    }

    final diagnoses = activeDiagnosesSummary?.trim() ?? '';
    if (diagnoses.isNotEmpty) {
      lines.add('Active diagnoses: $diagnoses');
    }

    return lines.join('\n');
  }
}

/// Ranked diagnosis candidate returned by either the offline diagnostic
/// library or OpenRouter Vision AI.
class PlantDiagnosisCandidate {
  const PlantDiagnosisCandidate({
    required this.id,
    required this.title,
    required this.causeCategory,
    required this.severity,
    required this.confidencePercent,
    required this.summary,
    required this.treatmentSteps,
    required this.preventionAdvice,
    required this.recommendQuarantine,
    this.recommendedTreatmentIntervalDays,
  });

  final String id;
  final String title;
  final String causeCategory;

  /// Severity rating normalized to `'low'`, `'moderate'`, or `'high'`.
  final String severity;
  final int confidencePercent;
  final String summary;
  final List<String> treatmentSteps;
  final String preventionAdvice;
  final bool recommendQuarantine;
  final int? recommendedTreatmentIntervalDays;

  /// Formats steps and prevention advice as a ready-to-save treatment plan
  /// string for `health_diagnoses.treatment_plan`.
  String get formattedTreatmentPlan {
    final buffer = StringBuffer();
    for (var i = 0; i < treatmentSteps.length; i++) {
      buffer.writeln('${i + 1}. ${treatmentSteps[i]}');
    }
    if (preventionAdvice.trim().isNotEmpty) {
      buffer.write('Prevention: ${preventionAdvice.trim()}');
    }
    return buffer.toString().trim();
  }
}

/// Outcome returned by [PlantDoctorService.diagnoseFromPhoto].
class PlantDiagnosisResult {
  const PlantDiagnosisResult({
    required this.candidates,
    required this.source,
    this.modelUsed,
    this.fallbackReason,
  });

  final List<PlantDiagnosisCandidate> candidates;
  final PlantDiagnosisSource source;
  final String? modelUsed;
  final String? fallbackReason;

  bool get isFromAi => source == PlantDiagnosisSource.openRouterAi;
}

/// Immutable ailment record stored in Leafia's offline diagnostic library.
class PlantAilmentEntry {
  const PlantAilmentEntry({
    required this.id,
    required this.title,
    required this.causeCategory,
    required this.severity,
    required this.affectedParts,
    required this.symptomTags,
    required this.keywords,
    required this.summary,
    required this.treatmentSteps,
    required this.preventionAdvice,
    required this.recommendQuarantine,
    this.recommendedTreatmentIntervalDays,
  });

  final String id;
  final String title;
  final String causeCategory;
  final String severity;
  final Set<AffectedPart> affectedParts;
  final List<String> symptomTags;
  final List<String> keywords;
  final String summary;
  final List<String> treatmentSteps;
  final String preventionAdvice;
  final bool recommendQuarantine;
  final int? recommendedTreatmentIntervalDays;

  PlantDiagnosisCandidate toCandidate({required int confidencePercent}) {
    return PlantDiagnosisCandidate(
      id: id,
      title: title,
      causeCategory: causeCategory,
      severity: severity,
      confidencePercent: confidencePercent.clamp(1, 100),
      summary: summary,
      treatmentSteps: treatmentSteps,
      preventionAdvice: preventionAdvice,
      recommendQuarantine: recommendQuarantine,
      recommendedTreatmentIntervalDays: recommendedTreatmentIntervalDays,
    );
  }
}

/// Hybrid Sick Plant Doctor engine:
/// 1. 100% offline symptom-triage library covering 26 common indoor and
///    veranda houseplant diseases, pests, and environmental stresses.
/// 2. Optional OpenRouter Vision leaf-photo diagnosis enriched with real Drift
///    plant context (`PlantDoctorContext`), degrading cleanly to the offline
///    library when unconfigured, offline, rate-limited, or timed out.
class PlantDoctorService {
  PlantDoctorService({required this.openRouterService});

  final OpenRouterService openRouterService;

  static const String _systemPrompt = '''
You are Leafia's expert indoor and veranda houseplant plant-doctor.
Diagnose the plant issue shown in the user's photo using any supplied plant passport context and symptom notes.
Return ONLY valid JSON (no markdown prose before or after) matching this exact schema:
{
  "candidates": [
    {
      "id": "overwatering_root_rot",
      "title": "Overwatering & Root Rot",
      "cause_category": "watering",
      "severity": "high",
      "confidence_percent": 88,
      "summary": "Soggy, oxygen-starved soil has damaged roots and triggered yellowing lower leaves.",
      "treatment_steps": [
        "Stop watering immediately and inspect roots for dark mushy tissue.",
        "Trim blackened roots with sterilized shears and repot into fresh aerated mix.",
        "Place in bright indirect light with steady airflow while recovering."
      ],
      "prevention_advice": "Always use a pot with drainage holes and let the top 2 inches dry before watering.",
      "recommend_quarantine": false,
      "recommended_treatment_interval_days": 5
    }
  ]
}
Rules:
- Provide 1 to 3 ranked candidates (highest confidence_percent first, 1..100).
- severity must be one of: low, moderate, high.
- cause_category should be a concise lowercase category such as watering, pest, fungal, bacterial, environmental, nutrient, root, physiological, or seasonal.
- Set recommend_quarantine true for contagious pests or fungal/bacterial infections.
- recommended_treatment_interval_days may be null or an integer between 1 and 30.
''';

  /// Built-in 100% offline diagnostic library (26 distinct indoor & veranda
  /// houseplant ailments).
  static const List<PlantAilmentEntry> offlineLibrary = [
    PlantAilmentEntry(
      id: 'overwatering_root_rot',
      title: 'Overwatering & Root Rot',
      causeCategory: 'watering',
      severity: 'high',
      affectedParts: {
        AffectedPart.leaves,
        AffectedPart.stems,
        AffectedPart.soilRoots,
      },
      symptomTags: [
        'Yellowing leaves',
        'Dark mushy or black spots',
        'Curling or drooping leaves',
        'Sudden leaf drop',
        'Mushy or blackened stem base',
        'Soil stays wet for days',
        'Sour, swampy or rotten odor',
        'Fuzzy white mold on soil',
      ],
      keywords: [
        'overwater',
        'overwatering',
        'root rot',
        'soggy',
        'wet soil',
        'mushy roots',
        'yellow lower leaves',
        'swampy',
        'no drainage',
        'damp',
      ],
      summary:
          'Constantly saturated potting mix suffocates roots and invites Pythium or Phytophthora decay, causing yellowing limp foliage even while the soil is wet.',
      treatmentSteps: [
        'Unpot the plant gently and shake off wet, compacted soil.',
        'Rinse roots under lukewarm water and trim away black, slimy, or foul-smelling roots with sterilized shears.',
        'Repot into a clean pot with drainage holes using a fresh, chunky well-draining mix.',
        'Hold off watering for several days and place in bright indirect light with good airflow.',
      ],
      preventionAdvice:
          'Always use pots with drainage holes, empty catch saucers after 15 minutes, and check soil moisture 2 inches deep before watering.',
      recommendQuarantine: false,
      recommendedTreatmentIntervalDays: 5,
    ),
    PlantAilmentEntry(
      id: 'underwatering',
      title: 'Underwatering / Dehydration Stress',
      causeCategory: 'watering',
      severity: 'moderate',
      affectedParts: {AffectedPart.leaves, AffectedPart.soilRoots},
      symptomTags: [
        'Curling or drooping leaves',
        'Brown crispy tips/edges',
        'Yellowing leaves',
        'Sudden leaf drop',
        'Bone-dry, pulling from pot',
      ],
      keywords: [
        'underwater',
        'underwatering',
        'dry',
        'thirsty',
        'wilting',
        'wilted',
        'crispy',
        'hydrophobic',
        'shrinking soil',
        'dehydrated',
      ],
      summary:
          'Prolonged dry potting mix deprives leaves of turgor pressure, causing rapid drooping, papery crisp leaf margins, and hydrophobic soil pulling away from pot walls.',
      treatmentSteps: [
        'Bottom-water the pot in a basin of room-temperature water for 25–30 minutes so dry hydrophobic soil rehydrates evenly.',
        'Allow excess water to drain completely before returning to its saucer.',
        'Trim fully dried brown leaves cleanly at the base once foliage perks up.',
      ],
      preventionAdvice:
          'Water thoroughly until water runs out of the drainage holes whenever the top 1–2 inches feel dry, and check terracotta pots more often in warm weather.',
      recommendQuarantine: false,
      recommendedTreatmentIntervalDays: 4,
    ),
    PlantAilmentEntry(
      id: 'spider_mites',
      title: 'Spider Mites',
      causeCategory: 'pest',
      severity: 'high',
      affectedParts: {AffectedPart.leaves, AffectedPart.pestsVisible},
      symptomTags: [
        'Fine webbing under leaves',
        'Silvery streaks or stippling',
        'Yellowing leaves',
        'Tiny fast dark/yellow specks',
      ],
      keywords: [
        'spider mite',
        'spider mites',
        'webbing',
        'webs',
        'stippling',
        'speckled',
        'dusty underside',
        'tiny red dots',
      ],
      summary:
          'Microscopic arachnids pierce leaf cells from the underside, leaving pale stippled speckles, dull bronzing, and fine silky webbing between stems and leaves.',
      treatmentSteps: [
        'Isolate the plant immediately from neighboring houseplants.',
        'Blast leaf undersides and stems thoroughly with a forceful lukewarm shower spray to dislodge mites and webs.',
        'Coat all leaf surfaces—especially undersides and petioles—with insecticidal soap or diluted neem oil solution.',
        'Repeat treatment every 4–5 days for at least 3 cycles to catch newly hatched eggs.',
      ],
      preventionAdvice:
          'Keep indoor humidity above 45%, wipe foliage monthly, and inspect new plants before placing them near your collection.',
      recommendQuarantine: true,
      recommendedTreatmentIntervalDays: 4,
    ),
    PlantAilmentEntry(
      id: 'fungus_gnats',
      title: 'Fungus Gnats',
      causeCategory: 'pest',
      severity: 'low',
      affectedParts: {AffectedPart.soilRoots, AffectedPart.pestsVisible},
      symptomTags: [
        'Tiny black flies on soil',
        'Tiny black gnats hovering',
        'Soil stays wet for days',
        'Fuzzy white mold on soil',
      ],
      keywords: [
        'fungus gnat',
        'fungus gnats',
        'gnats',
        'small black flies',
        'fruit flies in soil',
        'soil flies',
        'larvae',
      ],
      summary:
          'Tiny dark mosquito-like flies breed in the perpetually damp top layer of potting soil; while adults are mostly a nuisance, larvae nibble tender feeder roots.',
      treatmentSteps: [
        'Let the top 2 inches of soil dry out completely between waterings to break the egg-laying cycle.',
        'Place yellow sticky traps near the soil surface to capture adult flies.',
        'Drench soil with BTI (Bacillus thuringiensis israelensis / Mosquito Bits tea) at the next two waterings to eliminate larvae.',
        'Switch temporarily to bottom-watering so the top soil layer stays dry.',
      ],
      preventionAdvice:
          'Avoid keeping soil surfaces soggy, clear fallen organic debris from pots, and store bagged potting mix sealed.',
      recommendQuarantine: false,
      recommendedTreatmentIntervalDays: 7,
    ),
    PlantAilmentEntry(
      id: 'mealybugs',
      title: 'Mealybugs',
      causeCategory: 'pest',
      severity: 'high',
      affectedParts: {
        AffectedPart.stems,
        AffectedPart.pestsVisible,
        AffectedPart.leaves,
      },
      symptomTags: [
        'White cottony fluff',
        'Sticky residue on stems',
        'Sticky honeydew drops',
      ],
      keywords: [
        'mealybug',
        'mealybugs',
        'cotton',
        'white fluff',
        'fuzzy white bugs',
        'wax',
        'honeydew',
        'leaf axils',
      ],
      summary:
          'Soft-bodied sap-sucking insects coated in white cottony wax cluster in leaf axils, undersides, and crevices, secreting sticky honeydew and stunting new shoots.',
      treatmentSteps: [
        'Quarantine the affected plant right away to stop crawlers from spreading.',
        'Dab every visible white cluster directly with a cotton swab dipped in 70% isopropyl alcohol to dissolve their protective wax.',
        'Spray leaf joints, stems, and undersides thoroughly with insecticidal soap or neem oil.',
        'Check pot rims and soil line weekly and repeat treatments every 5–7 days until zero fluff reappears for 3 weeks.',
      ],
      preventionAdvice:
          'Quarantine newly purchased plants for 2 weeks and inspect stem nodes and curled emerging leaves regularly.',
      recommendQuarantine: true,
      recommendedTreatmentIntervalDays: 5,
    ),
    PlantAilmentEntry(
      id: 'thrips',
      title: 'Thrips',
      causeCategory: 'pest',
      severity: 'high',
      affectedParts: {AffectedPart.leaves, AffectedPart.pestsVisible},
      symptomTags: [
        'Silvery streaks or stippling',
        'Tiny fast dark/yellow specks',
        'Curling or drooping leaves',
      ],
      keywords: [
        'thrips',
        'thrip',
        'silvery scars',
        'black poop dots',
        'deformed new leaves',
        'slender bugs',
        'bronze streaks',
      ],
      summary:
          'Slender, fast-moving insects rasp plant tissue and lay eggs inside leaves, producing silvery-bronze scars, tiny black fecal specks, and twisted new foliage.',
      treatmentSteps: [
        'Quarantine the plant immediately—adult thrips can fly to neighboring pots.',
        'Prune heavily scarred leaves and dispose of them in a sealed bag.',
        'Rinse foliage thoroughly and apply spinosad or insecticidal soap covering both sides of every leaf.',
        'Place blue or yellow sticky cards nearby and repeat sprays every 4–5 days for 3–4 weeks to break pupal stages.',
      ],
      preventionAdvice:
          'Inspect new plants (especially Monstera, Philodendron, and Calathea) with a bright light and rinse dust off leaves monthly.',
      recommendQuarantine: true,
      recommendedTreatmentIntervalDays: 4,
    ),
    PlantAilmentEntry(
      id: 'scale',
      title: 'Scale Insects',
      causeCategory: 'pest',
      severity: 'moderate',
      affectedParts: {
        AffectedPart.stems,
        AffectedPart.pestsVisible,
        AffectedPart.leaves,
      },
      symptomTags: [
        'Brown waxy bumps on stems',
        'Sticky residue on stems',
        'Sticky honeydew drops',
      ],
      keywords: [
        'scale',
        'armored scale',
        'soft scale',
        'brown bumps',
        'shells on stem',
        'waxy bumps',
        'sticky leaves',
        'honeydew',
      ],
      summary:
          'Immature and adult scale anchor along stems and leaf midribs beneath hard brown or tan waxy domes, draining sap and leaving glossy sticky honeydew.',
      treatmentSteps: [
        'Isolate the plant and inspect nearby pots for sticky droplets.',
        'Gently scrape off visible bumps using a fingernail, soft toothbrush, or cotton swab soaked in 70% isopropyl alcohol.',
        'Apply horticultural oil or neem oil to suffocate microscopic crawlers hiding along stems and veins.',
        'Re-inspect weekly and repeat oil sprays every 7 days for 3 weeks.',
      ],
      preventionAdvice:
          'Wipe woody stems and leaf midribs periodically, especially on Ficus, Citrus, Hoya, and Schefflera.',
      recommendQuarantine: true,
      recommendedTreatmentIntervalDays: 7,
    ),
    PlantAilmentEntry(
      id: 'powdery_mildew',
      title: 'Powdery Mildew',
      causeCategory: 'fungal',
      severity: 'moderate',
      affectedParts: {AffectedPart.leaves, AffectedPart.stems},
      symptomTags: [
        'White powdery coating',
        'Curling or drooping leaves',
      ],
      keywords: [
        'powdery mildew',
        'white powder',
        'flour on leaves',
        'chalky spots',
        'fungus',
        'mildew',
      ],
      summary:
          'A surface fungal infection that forms dusty white flour-like patches across leaves and petioles in stagnant air with fluctuating indoor humidity.',
      treatmentSteps: [
        'Isolate the plant and avoid misting or wetting the foliage.',
        'Remove severely coated leaves cleanly without shaking spores onto healthy foliage.',
        'Spray affected foliage with a potassium bicarbonate, copper fungicide, or diluted neem oil solution.',
        'Increase gentle air circulation and move to brighter indirect light.',
      ],
      preventionAdvice:
          'Keep leaves dry overnight, space plants apart for airflow, and avoid crowding Begonias, African Violets, and herbs.',
      recommendQuarantine: true,
      recommendedTreatmentIntervalDays: 7,
    ),
    PlantAilmentEntry(
      id: 'leaf_spot',
      title: 'Fungal / Bacterial Leaf Spot',
      causeCategory: 'fungal',
      severity: 'moderate',
      affectedParts: {AffectedPart.leaves},
      symptomTags: [
        'Dark mushy or black spots',
        'Yellow halo around spots',
      ],
      keywords: [
        'leaf spot',
        'fungal spot',
        'bacterial spot',
        'yellow halo',
        'brown lesions',
        'black spots',
        'water soaked spots',
        'blight',
      ],
      summary:
          'Pathogens spread by splashing water create expanding dark brown or black lesions often ringed by a bright yellow halo.',
      treatmentSteps: [
        'Quarantine the plant and stop all misting or overhead watering immediately.',
        'Snip off spotted leaves using shears wiped with 70% alcohol between each cut.',
        'Apply a copper-based fungicide if new spots continue appearing and increase airflow around the canopy.',
      ],
      preventionAdvice:
          'Water directly at the soil line in the morning so foliage stays completely dry overnight.',
      recommendQuarantine: true,
      recommendedTreatmentIntervalDays: 7,
    ),
    PlantAilmentEntry(
      id: 'low_humidity_brown_tips',
      title: 'Low Humidity Brown Tips',
      causeCategory: 'environmental',
      severity: 'low',
      affectedParts: {AffectedPart.leaves},
      symptomTags: [
        'Brown crispy tips/edges',
      ],
      keywords: [
        'low humidity',
        'dry air',
        'brown tips',
        'crispy tips',
        'crispy edges',
        'heater',
        'ac vent',
        'calathea brown',
        'fern crispy',
      ],
      summary:
          'Dry indoor air below 40% RH pulls moisture out of thin tropical leaf tips faster than roots can replace it, browning the farthest margins.',
      treatmentSteps: [
        'Move the plant away from AC vents, radiators, and dry heating ducts.',
        'Raise ambient humidity to 50–65% using a cool-mist humidifier or grouping tropical plants together.',
        'Neatly trim only the dead brown tips following the natural leaf angle, leaving a hairline brown edge so live tissue does not re-seal.',
      ],
      preventionAdvice:
          'Keep humidity-loving ferns, Calathea, and Alocasia near a small room humidifier and maintain even soil moisture.',
      recommendQuarantine: false,
      recommendedTreatmentIntervalDays: null,
    ),
    PlantAilmentEntry(
      id: 'sunburn',
      title: 'Sunburn / Leaf Scorch',
      causeCategory: 'environmental',
      severity: 'moderate',
      affectedParts: {AffectedPart.leaves},
      symptomTags: [
        'Bleached/scorched patches',
        'Brown crispy tips/edges',
      ],
      keywords: [
        'sunburn',
        'scorch',
        'bleached',
        'sun damage',
        'white patches',
        'direct sun',
        'burnt leaves',
        'south window',
      ],
      summary:
          'Sudden intense direct sunlight overheats chloroplasts on exposed upper leaf faces, leaving pale bleached, papery tan, or crisped patches.',
      treatmentSteps: [
        'Move the plant back 2–4 feet from harsh window glass or filter midday sun with a sheer curtain.',
        'Check soil moisture and water deeply if the pot baked dry.',
        'Leave partially scorched leaves intact while green areas still photosynthesize; prune only completely dead blades.',
      ],
      preventionAdvice:
          'Acclimate houseplants gradually over 10–14 days when moving them to brighter veranda or south/west-facing windows.',
      recommendQuarantine: false,
      recommendedTreatmentIntervalDays: null,
    ),
    PlantAilmentEntry(
      id: 'etiolation',
      title: 'Etiolation / Low-Light Stretching',
      causeCategory: 'environmental',
      severity: 'low',
      affectedParts: {AffectedPart.stems, AffectedPart.leaves},
      symptomTags: [
        'Leggy, stretched-out stems',
      ],
      keywords: [
        'etiolation',
        'leggy',
        'stretched',
        'low light',
        'leaning',
        'long internodes',
        'pale growth',
        'small new leaves',
        'reverted variegation',
      ],
      summary:
          'Insufficient light forces stems to elongate with wide gaps between small, pale leaves as the plant reaches toward the nearest light source.',
      treatmentSteps: [
        'Relocate the plant closer to a bright window (verified with Leafia Light Meter) or add a full-spectrum LED grow light.',
        'Rotate the pot a quarter-turn weekly so growth stays upright and balanced.',
        'Prune overly leggy vines or crowns back to a healthy node—you can propagate the trimmings.',
      ],
      preventionAdvice:
          'Match each species to its recommended Lux band and clean dusty windows and leaves seasonally.',
      recommendQuarantine: false,
      recommendedTreatmentIntervalDays: null,
    ),
    PlantAilmentEntry(
      id: 'cold_draft_shock',
      title: 'Cold Draft Shock',
      causeCategory: 'environmental',
      severity: 'moderate',
      affectedParts: {AffectedPart.leaves, AffectedPart.stems},
      symptomTags: [
        'Sudden leaf drop',
        'Dark mushy or black spots',
        'Curling or drooping leaves',
        'Yellowing leaves',
      ],
      keywords: [
        'cold',
        'draft',
        'chill',
        'freezing',
        'winter window',
        'air conditioner',
        'blackened leaves',
        'shock',
      ],
      summary:
          'Chilly air currents below 13°C (55°F) or icy windowpanes rupture tropical leaf cells, causing glassy darkened patches, drooping, and sudden leaf drop.',
      treatmentSteps: [
        'Move the plant to a stable warm spot (18–26°C) away from cold glass, exterior doors, and AC blasts.',
        'Do not fertilize or overwater while the plant is recovering from chill injury.',
        'Wait 5–7 days for damaged tissue to define itself before trimming blackened leaves.',
      ],
      preventionAdvice:
          'Keep foliage from touching cold winter window glass and shield veranda plants whenever night temperatures dip below species limits.',
      recommendQuarantine: false,
      recommendedTreatmentIntervalDays: null,
    ),
    PlantAilmentEntry(
      id: 'rootbound_stress',
      title: 'Rootbound Stress',
      causeCategory: 'root',
      severity: 'moderate',
      affectedParts: {AffectedPart.soilRoots, AffectedPart.leaves},
      symptomTags: [
        'Roots circling or escaping pot',
        'Bone-dry, pulling from pot',
        'Brown crispy tips/edges',
      ],
      keywords: [
        'rootbound',
        'root bound',
        'potbound',
        'roots out drainage',
        'dries too fast',
        'stunted growth',
        'circling roots',
      ],
      summary:
          'Densely coiled roots crowd out potting substrate so water runs straight through, causing rapid wilting, stunted growth, and yellowing lower foliage.',
      treatmentSteps: [
        'Slide the rootball out to confirm dense circling roots at the base or sides.',
        'Gently tease apart tight outer roots with your fingers.',
        'Repot into a container only 1–2 inches wider in diameter with fresh, well-aerated potting mix.',
        'Water thoroughly to settle soil around roots and keep out of harsh direct sun for a few days.',
      ],
      preventionAdvice:
          'Check fast-growing houseplants every 12–18 months in spring and top-dress or step up one pot size before roots become matted.',
      recommendQuarantine: false,
      recommendedTreatmentIntervalDays: null,
    ),
    PlantAilmentEntry(
      id: 'fertilizer_burn',
      title: 'Fertilizer Burn / Salt Buildup',
      causeCategory: 'nutrient',
      severity: 'moderate',
      affectedParts: {AffectedPart.leaves, AffectedPart.soilRoots},
      symptomTags: [
        'White crusty salt buildup',
        'Brown crispy tips/edges',
      ],
      keywords: [
        'fertilizer burn',
        'overfertilize',
        'salt buildup',
        'white crust',
        'burnt tips',
        'nutrient burn',
        'crusty soil',
      ],
      summary:
          'Excess soluble fertilizer salts accumulate in potting media, drawing water away from delicate root hairs and scorching leaf margins and tips.',
      treatmentSteps: [
        'Flush the pot slowly with 3–4 times its volume of clean lukewarm water so dissolved salts drain out the bottom.',
        'Scrape away visible white mineral crust from the top half-inch of soil and replace with fresh mix.',
        'Pause all fertilizing for at least 6–8 weeks while new roots recover.',
      ],
      preventionAdvice:
          'Dilute liquid houseplant fertilizer to half strength, apply only to moist soil during active growth, and flush pots quarterly.',
      recommendQuarantine: false,
      recommendedTreatmentIntervalDays: 14,
    ),
    PlantAilmentEntry(
      id: 'iron_chlorosis',
      title: 'Iron Chlorosis / Nutrient Deficiency',
      causeCategory: 'nutrient',
      severity: 'low',
      affectedParts: {AffectedPart.leaves},
      symptomTags: [
        'Yellow leaves with green veins',
        'Yellowing leaves',
      ],
      keywords: [
        'chlorosis',
        'iron deficiency',
        'green veins',
        'interveinal',
        'pale new leaves',
        'nutrient deficiency',
        'magnesium',
        'high ph',
      ],
      summary:
          'Depleted potting mix or overly alkaline water locks up iron and micronutrients, turning young leaves pale yellow while the vein network remains dark green.',
      treatmentSteps: [
        'Feed with a balanced houseplant fertilizer containing chelated iron and trace micronutrients at half strength.',
        'Water with rainwater or filtered water if tap water is very hard/alkaline.',
        'If soil is over 2 years old and compacted, refresh with fresh pH-appropriate potting mix.',
      ],
      preventionAdvice:
          'Feed lightly every 2–4 weeks during spring and summer and avoid letting soil stay soggy, which blocks mineral uptake.',
      recommendQuarantine: false,
      recommendedTreatmentIntervalDays: 14,
    ),
    PlantAilmentEntry(
      id: 'edema',
      title: 'Edema / Oedema (Waterlogged Leaf Cells)',
      causeCategory: 'physiological',
      severity: 'low',
      affectedParts: {AffectedPart.leaves, AffectedPart.soilRoots},
      symptomTags: [
        'Translucent blisters/bumps',
        'Soil stays wet for days',
      ],
      keywords: [
        'edema',
        'oedema',
        'blisters',
        'translucent',
        'waterlogged cells',
        'corky bumps',
        'clear spots',
        'guttation',
      ],
      summary:
          'When roots absorb water faster than leaves can transpire it—often in cool, humid, low-light conditions—leaf cells swell into translucent blisters that later turn corky.',
      treatmentSteps: [
        'Let the potting mix dry down further between waterings and never leave the pot standing in water.',
        'Move the plant to brighter indirect light and increase gentle room airflow to boost transpiration.',
        'Avoid watering late at night; existing corky scars will not fade, but new leaves will emerge smooth.',
      ],
      preventionAdvice:
          'Water in the morning, use airy soil with perlite/bark, and reduce watering frequency during cloudy cool spells.',
      recommendQuarantine: false,
      recommendedTreatmentIntervalDays: null,
    ),
    PlantAilmentEntry(
      id: 'repot_shock',
      title: 'Repot / Transplant Shock',
      causeCategory: 'root',
      severity: 'low',
      affectedParts: {AffectedPart.leaves, AffectedPart.stems},
      symptomTags: [
        'Wilting after recent repot',
        'Curling or drooping leaves',
        'Yellowing leaves',
        'Sudden leaf drop',
      ],
      keywords: [
        'repot shock',
        'transplant shock',
        'just repotted',
        'droopy after repot',
        'wilting after repotting',
        'root disturbance',
      ],
      summary:
          'Disturbed fine root hairs temporarily struggle to absorb moisture right after repotting, causing limp foliage or a few yellowing older leaves for 1–2 weeks.',
      treatmentSteps: [
        'Keep the plant in gentle medium-bright indirect light (out of direct sun) while roots re-establish.',
        'Ensure soil is lightly moist—not drenched—and avoid re-watering if the new mix still feels damp.',
        'Skip fertilizer for 4–6 weeks until fresh active growth resumes.',
      ],
      preventionAdvice:
          'Step up only 1–2 inches in pot diameter, handle roots gently, and avoid repotting during winter dormancy.',
      recommendQuarantine: false,
      recommendedTreatmentIntervalDays: null,
    ),
    PlantAilmentEntry(
      id: 'crown_rot',
      title: 'Crown & Stem Base Rot',
      causeCategory: 'fungal',
      severity: 'high',
      affectedParts: {AffectedPart.stems, AffectedPart.soilRoots, AffectedPart.leaves},
      symptomTags: [
        'Mushy or blackened stem base',
        'Soft, collapsing crown',
        'Dark mushy or black spots',
        'Soil stays wet for days',
        'Sour, swampy or rotten odor',
      ],
      keywords: [
        'crown rot',
        'stem rot',
        'base rot',
        'mushy center',
        'collapsing stem',
        'water in crown',
        'black base',
      ],
      summary:
          'Water trapped inside leaf rosettes or soil piled high against the stem collar breeds rapid fungal/bacterial decay that collapses the central growing point.',
      treatmentSteps: [
        'Remove the plant from damp soil immediately and cut away all soft, blackened crown or stem tissue with a sterile blade.',
        'If the base is destroyed, take healthy upper stem or node cuttings to propagate and save the plant.',
        'Dust remaining clean cuts with cinnamon or a fungicide, let callous, and repot at proper shallow depth.',
      ],
      preventionAdvice:
          'Bottom-water rosette plants (African Violets, Orchids, Peperomia, Succulents) and never bury the crown below the soil line.',
      recommendQuarantine: true,
      recommendedTreatmentIntervalDays: 5,
    ),
    PlantAilmentEntry(
      id: 'botrytis_gray_mold',
      title: 'Botrytis Gray Mold',
      causeCategory: 'fungal',
      severity: 'high',
      affectedParts: {AffectedPart.stems, AffectedPart.leaves, AffectedPart.soilRoots},
      symptomTags: [
        'Fuzzy gray mold on stems',
        'Soft, collapsing crown',
        'Dark mushy or black spots',
        'Fuzzy white mold on soil',
      ],
      keywords: [
        'botrytis',
        'gray mold',
        'grey mold',
        'fuzzy mold',
        'moldy stems',
        'flower blight',
        'damp rot',
      ],
      summary:
          'Cool, damp, stagnant conditions allow Botrytis cinerea fungus to colonize flowers, bruised leaves, and stems with dusty gray-brown fuzzy spores.',
      treatmentSteps: [
        'Isolate the plant immediately and gently bag and prune away all fuzzy or mushy stems and faded flowers.',
        'Clear all fallen dead petals and leaves from the soil surface.',
        'Move to a warmer, well-ventilated spot, stop misting, and apply a copper or bio-fungicide spray.',
      ],
      preventionAdvice:
          'Deadhead spent blooms promptly, maintain airflow around dense foliage, and avoid wet leaves in cool rooms.',
      recommendQuarantine: true,
      recommendedTreatmentIntervalDays: 5,
    ),
    PlantAilmentEntry(
      id: 'aphids',
      title: 'Aphids',
      causeCategory: 'pest',
      severity: 'moderate',
      affectedParts: {
        AffectedPart.pestsVisible,
        AffectedPart.leaves,
        AffectedPart.stems,
      },
      symptomTags: [
        'Tiny green/black clusters',
        'Sticky honeydew drops',
        'Sticky residue on stems',
        'Curling or drooping leaves',
        'Yellowing leaves',
      ],
      keywords: [
        'aphid',
        'aphids',
        'green bugs',
        'black bugs',
        'new shoots',
        'buds',
        'honeydew',
        'curled tips',
      ],
      summary:
          'Soft, pear-shaped sap-suckers cluster rapidly on tender new shoots and flower buds, curling young leaves and dripping sticky honeydew.',
      treatmentSteps: [
        'Quarantine the plant and rinse tender tips under a steady cool-lukewarm stream of water to knock clusters off.',
        'Spray affected shoots and undersides thoroughly with insecticidal soap or diluted neem oil.',
        'Re-check emerging tips every 3–4 days and repeat spray if any survivors remain.',
      ],
      preventionAdvice:
          'Avoid excess high-nitrogen fertilizer that triggers overly soft flush growth, and inspect veranda plants brought indoors.',
      recommendQuarantine: true,
      recommendedTreatmentIntervalDays: 4,
    ),
    PlantAilmentEntry(
      id: 'whiteflies',
      title: 'Whiteflies',
      causeCategory: 'pest',
      severity: 'moderate',
      affectedParts: {
        AffectedPart.pestsVisible,
        AffectedPart.leaves,
        AffectedPart.stems,
      },
      symptomTags: [
        'Tiny white moths when shaken',
        'Sticky honeydew drops',
        'Sticky residue on stems',
        'Yellowing leaves',
      ],
      keywords: [
        'whitefly',
        'whiteflies',
        'white flies',
        'tiny white moths',
        'cloud of white bugs',
        'underside eggs',
        'honeydew',
      ],
      summary:
          'Tiny chalk-white winged insects flutter up in a cloud when foliage is brushed; their nymphs feed beneath leaves, causing yellowing and sticky honeydew.',
      treatmentSteps: [
        'Isolate the plant and hang yellow sticky traps right at canopy height to catch flying adults.',
        'Spray leaf undersides thoroughly with insecticidal soap or neem oil early in the morning when adults are sluggish.',
        'Repeat underside sprays every 4–5 days for 3 weeks to eliminate newly hatched nymphs.',
      ],
      preventionAdvice:
          'Inspect undersides of veranda herbs, hibiscus, and fuchsias before bringing them indoors.',
      recommendQuarantine: true,
      recommendedTreatmentIntervalDays: 4,
    ),
    PlantAilmentEntry(
      id: 'heat_leaf_curl',
      title: 'Heat Stress & Leaf Curling',
      causeCategory: 'environmental',
      severity: 'moderate',
      affectedParts: {AffectedPart.leaves},
      symptomTags: [
        'Curling or drooping leaves',
        'Brown crispy tips/edges',
        'Bleached/scorched patches',
      ],
      keywords: [
        'heat stress',
        'too hot',
        'curling inward',
        'taco leaves',
        'summer veranda',
        'radiator',
        'wilting in afternoon',
      ],
      summary:
          'Excessive ambient heat above 30°C (86°F) or hot reflected veranda glass causes leaves to curl inward to conserve moisture and droop during peak afternoon hours.',
      treatmentSteps: [
        'Move the pot to a cooler shaded spot with gentle airflow away from hot glass or heat appliances.',
        'Check soil moisture and water thoroughly in the cooler morning hours if dry.',
        'Boost nearby ambient humidity and pause fertilizing until temperatures normalize.',
      ],
      preventionAdvice:
          'Shield veranda plants with shade cloth during heatwaves and water early in the morning before peak heat.',
      recommendQuarantine: false,
      recommendedTreatmentIntervalDays: null,
    ),
    PlantAilmentEntry(
      id: 'fluoride_mineral_burn',
      title: 'Fluoride / Hard-Water Mineral Burn',
      causeCategory: 'nutrient',
      severity: 'low',
      affectedParts: {AffectedPart.leaves, AffectedPart.soilRoots},
      symptomTags: [
        'Brown crispy tips/edges',
        'White crusty salt buildup',
      ],
      keywords: [
        'fluoride',
        'chlorine',
        'tap water',
        'hard water',
        'mineral burn',
        'spider plant brown tips',
        'dracaena tips',
        'calathea tap water',
      ],
      summary:
          'Sensitive species (Calathea, Maranta, Dracaena, Spider Plant, Peace Lily) accumulate fluoride, chlorine, and dissolved calcium from tap water at leaf tips.',
      treatmentSteps: [
        'Switch to rainwater, distilled water, or reverse-osmosis filtered water for sensitive plants.',
        'Flush potting soil once with filtered or distilled water to rinse accumulated tap minerals.',
        'Trim scorched brown tips neatly with clean scissors if desired.',
      ],
      preventionAdvice:
          'Use filtered or collected rainwater routinely for tap-water-sensitive tropicals and flush pots every 2–3 months.',
      recommendQuarantine: false,
      recommendedTreatmentIntervalDays: null,
    ),
    PlantAilmentEntry(
      id: 'seasonal_dormancy_drop',
      title: 'Seasonal Dormancy & Natural Leaf Drop',
      causeCategory: 'seasonal',
      severity: 'low',
      affectedParts: {AffectedPart.leaves},
      symptomTags: [
        'Sudden leaf drop',
        'Yellowing leaves',
      ],
      keywords: [
        'dormancy',
        'dormant',
        'winter drop',
        'autumn',
        'seasonal',
        'older leaves yellowing',
        'natural shed',
        'short days',
      ],
      summary:
          'Shorter daylight hours and cooler indoor temperatures slow metabolism in autumn and winter, causing plants (especially Ficus, Alocasia, Oxalis, and Caladium) to shed older leaves naturally.',
      treatmentSteps: [
        'Verify roots are firm and no pests are present before assuming simple dormancy.',
        'Cut back watering frequency and stop fertilizing until bright spring growth returns.',
        'Maximize winter light by moving the plant closer to an unobstructed bright window (away from cold drafts).',
      ],
      preventionAdvice:
          'Expect slower water uptake during short days and adjust watering intervals seasonally rather than sticking to a rigid summer schedule.',
      recommendQuarantine: false,
      recommendedTreatmentIntervalDays: null,
    ),
    PlantAilmentEntry(
      id: 'sooty_mold',
      title: 'Sooty Mold',
      causeCategory: 'fungal',
      severity: 'low',
      affectedParts: {
        AffectedPart.leaves,
        AffectedPart.stems,
        AffectedPart.pestsVisible,
      },
      symptomTags: [
        'Black sooty coating',
        'Sticky honeydew drops',
        'Sticky residue on stems',
      ],
      keywords: [
        'sooty mold',
        'black soot',
        'black dust',
        'ashy leaves',
        'honeydew mold',
        'sticky black',
      ],
      summary:
          'A superficial dark fungus grows on sticky honeydew excreted by sap-sucking pests (scale, aphids, mealybugs, or whiteflies), blocking light from reaching leaves.',
      treatmentSteps: [
        'Inspect stems and leaf undersides carefully to identify and treat the underlying sap-sucking pest first.',
        'Wipe the black sooty film gently off both sides of leaves using a damp cloth with a drop of mild castile soap.',
        'Rinse leaves clean with lukewarm water and dry in a bright breezy spot.',
      ],
      preventionAdvice:
          'Catch honeydew-producing pests early—once pests are cleared, sooty mold cannot regrow.',
      recommendQuarantine: true,
      recommendedTreatmentIntervalDays: 7,
    ),
  ];

  /// 100% offline symptom-triage matcher over [offlineLibrary].
  static List<PlantDiagnosisCandidate> diagnoseOffline({
    AffectedPart? part,
    Set<String> symptoms = const {},
    String query = '',
    int limit = 5,
  }) {
    if (limit <= 0) return const [];

    final normalizedSymptoms = symptoms
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toSet();
    final normalizedQuery = query.trim().toLowerCase();
    final queryTokens = _tokenize(normalizedQuery);

    if (part == null && normalizedSymptoms.isEmpty && normalizedQuery.isEmpty) {
      return offlineLibrary
          .take(limit)
          .map((e) => e.toCandidate(confidencePercent: 60))
          .toList();
    }

    final scored = <({PlantAilmentEntry entry, int score, int maxPossible})>[];

    for (final entry in offlineLibrary) {
      var score = 0;
      var maxPossible = 0;

      if (part != null) {
        maxPossible += 22;
        if (entry.affectedParts.contains(part)) {
          score += 22;
        }
      }

      if (normalizedSymptoms.isNotEmpty) {
        final entryTagsLower = entry.symptomTags
            .map((t) => t.toLowerCase())
            .toList();
        final entryHaystack = _entryHaystack(entry);

        for (final sym in normalizedSymptoms) {
          maxPossible += 38;
          if (entryTagsLower.contains(sym)) {
            score += 38;
          } else if (entryTagsLower.any(
            (tag) => tag.contains(sym) || sym.contains(tag),
          )) {
            score += 28;
          } else {
            final symTokens = _tokenize(sym);
            final matchedTokens = symTokens
                .where((tok) => entryHaystack.contains(tok))
                .length;
            if (symTokens.isNotEmpty && matchedTokens > 0) {
              score += ((matchedTokens / symTokens.length) * 20).round();
            }
          }
        }
      }

      if (normalizedQuery.isNotEmpty) {
        maxPossible += 50;
        final titleLower = entry.title.toLowerCase();
        final idLower = entry.id.toLowerCase();
        final keywordsLower = entry.keywords
            .map((k) => k.toLowerCase())
            .toList();
        final tagsLower = entry.symptomTags
            .map((t) => t.toLowerCase())
            .toList();
        final summaryLower = entry.summary.toLowerCase();

        var queryScore = 0;
        if (titleLower == normalizedQuery || idLower == normalizedQuery) {
          queryScore = 60;
        } else if (titleLower.contains(normalizedQuery) ||
            idLower.contains(normalizedQuery)) {
          queryScore = 46;
        } else if (keywordsLower.any(
          (k) => k.contains(normalizedQuery) || normalizedQuery.contains(k),
        )) {
          queryScore = 42;
        } else if (tagsLower.any((t) => t.contains(normalizedQuery))) {
          queryScore = 36;
        } else if (summaryLower.contains(normalizedQuery)) {
          queryScore = 24;
        }

        if (queryTokens.isNotEmpty) {
          var tokenScore = 0;
          for (final token in queryTokens) {
            if (titleLower.contains(token)) {
              tokenScore += 22;
            } else if (keywordsLower.any((k) => k.contains(token))) {
              tokenScore += 16;
            } else if (tagsLower.any((t) => t.contains(token))) {
              tokenScore += 12;
            } else if (summaryLower.contains(token)) {
              tokenScore += 6;
            }
          }
          if (tokenScore > queryScore) {
            queryScore = tokenScore;
          }
        }

        score += queryScore;
      }

      if (score > 0) {
        scored.add((entry: entry, score: score, maxPossible: maxPossible));
      }
    }

    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final bySeverity = _severityRank(b.entry.severity).compareTo(
        _severityRank(a.entry.severity),
      );
      if (bySeverity != 0) return bySeverity;
      return a.entry.title.compareTo(b.entry.title);
    });

    return scored.take(limit).map((item) {
      final denom = item.maxPossible > 0 ? item.maxPossible : 50;
      final ratio = (item.score / denom).clamp(0.32, 0.95);
      final confidence = (ratio * 100).round().clamp(32, 95);
      return item.entry.toCandidate(confidencePercent: confidence);
    }).toList();
  }

  /// Diagnoses a leaf/plant close-up photo via OpenRouter Vision AI using
  /// optional [plantContext] and [symptomNotes]. Degrades cleanly to
  /// [offlineLibrary] on missing API key, 401/429 errors, timeout, or offline.
  Future<PlantDiagnosisResult> diagnoseFromPhoto({
    required Uint8List imageBytes,
    PlantDoctorContext? plantContext,
    String? symptomNotes,
  }) async {
    final notes = (symptomNotes ?? '').trim();
    final contextSummary = plantContext?.toPromptSummary() ?? '';

    final userPromptBuffer = StringBuffer(
      'Diagnose any disease, pest, watering, root, nutrient, or environmental stress visible on this houseplant.',
    );
    if (notes.isNotEmpty) {
      userPromptBuffer.write('\n\nObserved symptoms from owner:\n$notes');
    }
    if (contextSummary.isNotEmpty) {
      userPromptBuffer.write('\n\nPlant Passport & Care Context:\n$contextSummary');
    }

    try {
      final completion = await openRouterService.chatCompletion(
        systemPrompt: _systemPrompt,
        userPrompt: userPromptBuffer.toString(),
        imageBytes: imageBytes,
        temperature: 0.2,
        maxTokens: 1200,
      );

      final parsed = parseAiCandidates(completion.content);
      if (parsed.isEmpty) {
        return PlantDiagnosisResult(
          candidates: _buildOfflineFallbackCandidates(
            symptomNotes: notes,
            plantContext: plantContext,
          ),
          source: PlantDiagnosisSource.offlineLibrary,
          fallbackReason:
              'Vision model could not extract structured diagnoses. Showing offline diagnostic matches instead.',
        );
      }

      return PlantDiagnosisResult(
        candidates: parsed.take(3).toList(),
        source: PlantDiagnosisSource.openRouterAi,
        modelUsed: completion.modelUsed,
      );
    } on OpenRouterException catch (e) {
      return PlantDiagnosisResult(
        candidates: _buildOfflineFallbackCandidates(
          symptomNotes: notes,
          plantContext: plantContext,
        ),
        source: PlantDiagnosisSource.offlineLibrary,
        fallbackReason: e.message,
      );
    } catch (_) {
      return PlantDiagnosisResult(
        candidates: _buildOfflineFallbackCandidates(
          symptomNotes: notes,
          plantContext: plantContext,
        ),
        source: PlantDiagnosisSource.offlineLibrary,
        fallbackReason:
            'Could not complete cloud visual diagnosis. Showing offline diagnostic library matches.',
      );
    }
  }

  /// Parses structured JSON candidates from an OpenRouter Vision response,
  /// normalizing severity values and falling back to offline library guidance
  /// when individual fields are omitted.
  static List<PlantDiagnosisCandidate> parseAiCandidates(String rawText) {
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

    final results = <PlantDiagnosisCandidate>[];
    for (final item in rawList) {
      if (item is! Map<String, dynamic>) continue;

      final rawTitle = (item['title'] as String?)?.trim() ?? '';
      if (rawTitle.isEmpty) continue;

      final rawId = (item['id'] as String?)?.trim() ?? '';
      final normalizedId = rawId.isNotEmpty
          ? _slugify(rawId)
          : _slugify(rawTitle);

      final localMatch = _findLibraryMatch(id: normalizedId, title: rawTitle);

      final causeCategory = _nonEmptyOr(
        (item['cause_category'] as String?)?.toLowerCase(),
        localMatch?.causeCategory ?? 'environmental',
      );
      final severity = _normalizeSeverity(
        item['severity'] as String?,
        fallback: localMatch?.severity ?? 'moderate',
      );

      final rawConfidence = item['confidence_percent'];
      final confidence = rawConfidence is num
          ? rawConfidence.round().clamp(1, 100)
          : 75;

      final summary = _nonEmptyOr(
        item['summary'] as String?,
        localMatch?.summary ??
            'Visual stress detected on foliage. Inspect roots, soil moisture, and leaf undersides closely.',
      );

      final parsedSteps = <String>[];
      final rawSteps = item['treatment_steps'];
      if (rawSteps is List) {
        for (final step in rawSteps) {
          if (step is String && step.trim().isNotEmpty) {
            parsedSteps.add(step.trim());
          }
        }
      }
      final treatmentSteps = parsedSteps.isNotEmpty
          ? parsedSteps
          : (localMatch?.treatmentSteps ??
                const [
                  'Isolate the plant if pests or spreading spots are visible.',
                  'Check soil moisture and root health before watering again.',
                  'Remove heavily damaged foliage with clean shears.',
                ]);

      final preventionAdvice = _nonEmptyOr(
        item['prevention_advice'] as String?,
        localMatch?.preventionAdvice ??
            'Maintain consistent light, well-draining soil, and weekly leaf inspections.',
      );

      final rawQuarantine = item['recommend_quarantine'];
      final recommendQuarantine = rawQuarantine is bool
          ? rawQuarantine
          : (localMatch?.recommendQuarantine ??
                (causeCategory == 'pest' ||
                    causeCategory == 'fungal' ||
                    causeCategory == 'bacterial'));

      final rawInterval = item['recommended_treatment_interval_days'];
      final int? intervalDays;
      if (rawInterval is num && rawInterval >= 1 && rawInterval <= 30) {
        intervalDays = rawInterval.round();
      } else {
        intervalDays = localMatch?.recommendedTreatmentIntervalDays;
      }

      results.add(
        PlantDiagnosisCandidate(
          id: localMatch?.id ?? normalizedId,
          title: rawTitle,
          causeCategory: causeCategory,
          severity: severity,
          confidencePercent: confidence,
          summary: summary,
          treatmentSteps: treatmentSteps,
          preventionAdvice: preventionAdvice,
          recommendQuarantine: recommendQuarantine,
          recommendedTreatmentIntervalDays: intervalDays,
        ),
      );
    }

    results.sort((a, b) => b.confidencePercent.compareTo(a.confidencePercent));
    return results;
  }

  static List<PlantDiagnosisCandidate> _buildOfflineFallbackCandidates({
    required String symptomNotes,
    PlantDoctorContext? plantContext,
  }) {
    final cueParts = <String>[];
    if (symptomNotes.isNotEmpty) {
      cueParts.add(symptomNotes);
    }
    if (plantContext != null) {
      if (plantContext.stillDampCount >= 2 ||
          plantContext.hasDrainage == false) {
        cueParts.add('overwatering root rot soil stays wet');
      }
      if (plantContext.lightLevel == LightLevel.low &&
          (plantContext.measuredLux == null ||
              plantContext.measuredLux! < 400)) {
        cueParts.add('low light stretching');
      }
    }

    if (cueParts.isNotEmpty) {
      final matched = diagnoseOffline(query: cueParts.join(' '), limit: 5);
      if (matched.isNotEmpty) return matched;
    }

    return diagnoseOffline(limit: 5);
  }

  static PlantAilmentEntry? _findLibraryMatch({
    required String id,
    required String title,
  }) {
    final titleLower = title.toLowerCase();
    for (final entry in offlineLibrary) {
      if (entry.id == id || entry.title.toLowerCase() == titleLower) {
        return entry;
      }
    }
    for (final entry in offlineLibrary) {
      if (entry.title.toLowerCase().contains(titleLower) ||
          titleLower.contains(entry.title.toLowerCase())) {
        return entry;
      }
    }
    return null;
  }

  static String _entryHaystack(PlantAilmentEntry entry) {
    return [
      entry.id,
      entry.title,
      entry.causeCategory,
      ...entry.symptomTags,
      ...entry.keywords,
      entry.summary,
    ].join(' ').toLowerCase();
  }

  static List<String> _tokenize(String text) {
    if (text.isEmpty) return const [];
    const stopWords = {
      'the',
      'and',
      'for',
      'with',
      'from',
      'that',
      'this',
      'have',
      'has',
      'are',
      'was',
      'were',
      'not',
      'but',
      'can',
      'into',
      'onto',
      'over',
      'under',
      'very',
      'just',
      'been',
      'plant',
      'leaves',
      'leaf',
    };
    return text
        .split(RegExp(r'[^a-z0-9]+'))
        .where((w) => w.length >= 3 && !stopWords.contains(w))
        .toSet()
        .toList();
  }

  static int _severityRank(String severity) {
    return switch (severity.toLowerCase()) {
      'high' => 3,
      'moderate' => 2,
      _ => 1,
    };
  }

  static String _normalizeSeverity(String? raw, {required String fallback}) {
    final value = raw?.trim().toLowerCase() ?? '';
    return switch (value) {
      'low' || 'mild' || 'minor' => 'low',
      'moderate' || 'medium' => 'moderate',
      'high' || 'severe' || 'critical' => 'high',
      _ => fallback,
    };
  }

  static String _slugify(String raw) {
    final slug = raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return slug.isEmpty ? 'unknown_ailment' : slug;
  }

  static String _nonEmptyOr(String? candidate, String fallback) {
    final trimmed = candidate?.trim() ?? '';
    return trimmed.isNotEmpty ? trimmed : fallback;
  }

  static String? _extractJsonObject(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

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
}
