import 'dart:math' as math;

import 'package:drift/drift.dart' hide Column;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/core/services/openrouter_service.dart';
import 'package:leafia/core/services/plant_doctor_service.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/daos/plants_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/providers/tools_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Hybrid offline symptom checker + optional OpenRouter Vision plant doctor.
///
/// Exported as a top-level provider so widget tests can override it cleanly.
final plantDoctorServiceProvider = Provider<PlantDoctorService>(
  (ref) => PlantDoctorService(
    openRouterService: ref.watch(openRouterServiceProvider),
  ),
);

/// Reactive stream of the most recent care logs for a plant (used to construct
/// real [PlantDoctorContext] including `stillDampSnoozed` counts).
final _doctorPlantCareLogsProvider = StreamProvider.family<List<CareLog>, int>(
  (ref, plantId) {
    final db = ref.watch(appDatabaseProvider);
    return (db.select(db.careLogs)
          ..where((t) => t.plantId.equals(plantId))
          ..orderBy([
            (t) => OrderingTerm.desc(t.loggedAt),
            (t) => OrderingTerm.desc(t.id),
          ])
          ..limit(20))
        .watch();
  },
);

/// Reactive stream of logged health diagnoses for a plant (used to populate
/// active diagnoses in [PlantDoctorContext]).
final _doctorPlantDiagnosesProvider =
    StreamProvider.family<List<HealthDiagnose>, int>((ref, plantId) {
      return ref
          .watch(healthDiagnosesDaoProvider)
          .watchDiagnosesForPlant(plantId);
    });

enum _DoctorMode { symptomChecker, leafPhotoAi }

/// Sick Plant Doctor screen (`/tools/doctor`).
///
/// Combines a 100% offline symptom-triage engine covering 26 common houseplant
/// diseases, pests, and environmental stresses with optional OpenRouter Vision
/// leaf-photo diagnosis enriched by the selected plant's real Drift context.
class PlantDoctorScreen extends ConsumerStatefulWidget {
  const PlantDoctorScreen({super.key, this.initialPlantId});

  final int? initialPlantId;

  @override
  ConsumerState<PlantDoctorScreen> createState() => _PlantDoctorScreenState();
}

class _PlantDoctorScreenState extends ConsumerState<PlantDoctorScreen> {
  final _symptomSearchController = TextEditingController();
  final _photoNotesController = TextEditingController();

  _DoctorMode _mode = _DoctorMode.symptomChecker;
  int? _selectedPlantId;

  // Offline symptom checker state
  AffectedPart _activePart = AffectedPart.leaves;
  bool _filterByActivePart = false;
  final Set<String> _selectedSymptoms = <String>{};
  String _symptomQuery = '';

  // Leaf Photo AI state
  Uint8List? _capturedBytes;
  String? _savedRelativePhotoPath;
  bool _isDiagnosing = false;
  PlantDiagnosisResult? _aiResult;

  // Interactive treatment checklist state: key = '<candidateId>:<stepIndex>'
  final Set<String> _checkedSteps = <String>{};
  final Set<String> _savedCandidateIds = <String>{};
  bool _isActionBusy = false;

  @override
  void initState() {
    super.initState();
    _selectedPlantId = widget.initialPlantId;
  }

  @override
  void didUpdateWidget(covariant PlantDoctorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialPlantId != widget.initialPlantId) {
      _selectedPlantId = widget.initialPlantId;
    }
  }

  @override
  void dispose() {
    _symptomSearchController.dispose();
    _photoNotesController.dispose();
    super.dispose();
  }

  void _handleBack() {
    HapticFeedback.selectionClick();
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _openSettings() {
    HapticFeedback.selectionClick();
    GoRouter.maybeOf(context)?.push('/settings');
  }

  PlantDoctorContext? _buildPlantDoctorContext({
    required PlantSummary? summary,
    required PlantPassportData? passport,
    required List<CareLog> recentLogs,
    required List<HealthDiagnose> diagnoses,
  }) {
    final plant = passport?.plant ?? summary?.plant;
    final space = passport?.space ?? summary?.space;
    if (plant == null || space == null) return null;

    final soilMixName = passport?.soilMix?.name ?? summary?.soilMix?.name;

    final loggedStillDampCount = recentLogs
        .where((log) => log.action == CareLogAction.stillDampSnoozed)
        .length;
    final scheduleSnoozes =
        passport?.primaryWaterSchedule?.snoozeCountCurrentCycle ??
        summary?.nextWaterSchedule?.snoozeCountCurrentCycle ??
        0;
    final stillDampCount = math.max(loggedStillDampCount, scheduleSnoozes);

    String? recentCareSummary;
    if (recentLogs.isNotEmpty) {
      recentCareSummary = recentLogs
          .take(4)
          .map(
            (log) =>
                '${log.taskType.displayName} (${log.action.displayName})',
          )
          .join(', ');
    } else {
      final waterSchedule =
          passport?.primaryWaterSchedule ?? summary?.nextWaterSchedule;
      if (waterSchedule != null) {
        recentCareSummary = 'Water every ${waterSchedule.intervalDays}d';
      }
    }

    final activeDiagnosisTitles = diagnoses
        .where((d) => d.status != HealthDiagnosisStatus.recovered)
        .map((d) => '${d.diagnosisTitle} (${d.status.displayName})')
        .toList();
    final activeDiagnosesSummary = activeDiagnosisTitles.isEmpty
        ? null
        : activeDiagnosisTitles.join(', ');

    return PlantDoctorContext(
      plantId: plant.id,
      nickname: plant.nickname,
      speciesName: plant.speciesName,
      potMaterial: plant.potMaterial,
      potSizeInches: plant.potSizeInches,
      hasDrainage: plant.hasDrainage,
      soilMixName: soilMixName,
      spaceName: space.name,
      lightLevel: space.lightLevel,
      measuredLux: space.measuredLux,
      recentCareSummary: recentCareSummary,
      stillDampCount: stillDampCount,
      activeDiagnosesSummary: activeDiagnosesSummary,
    );
  }

  PlantDoctorContext? _readCurrentPlantContext() {
    final summaries =
        ref.read(plantSummariesStreamProvider).asData?.value ??
        const <PlantSummary>[];
    PlantSummary? selectedSummary;
    if (_selectedPlantId != null) {
      for (final s in summaries) {
        if (s.plant.id == _selectedPlantId) {
          selectedSummary = s;
          break;
        }
      }
    }
    final effectivePlantId = selectedSummary?.plant.id ?? _selectedPlantId;
    if (effectivePlantId == null) return null;

    final passport = ref
        .read(plantPassportStreamProvider(effectivePlantId))
        .asData
        ?.value;
    final recentLogs =
        ref.read(_doctorPlantCareLogsProvider(effectivePlantId)).asData?.value ??
        const <CareLog>[];
    final diagnoses =
        ref.read(_doctorPlantDiagnosesProvider(effectivePlantId)).asData?.value ??
        const <HealthDiagnose>[];

    return _buildPlantDoctorContext(
      summary: selectedSummary,
      passport: passport,
      recentLogs: recentLogs,
      diagnoses: diagnoses,
    );
  }

  Future<void> _pickAndDiagnose(ImageSource source) async {
    if (_isDiagnosing) return;
    HapticFeedback.selectionClick();

    final picker = ref.read(scannerPhotoPickerProvider);
    final picked = await picker(source);
    if (!mounted || picked == null) return;

    setState(() {
      _mode = _DoctorMode.leafPhotoAi;
      _capturedBytes = picked.bytes;
      _savedRelativePhotoPath = null;
      _aiResult = null;
    });

    await _runPhotoDiagnosis();
  }

  Future<void> _runPhotoDiagnosis() async {
    final bytes = _capturedBytes;
    if (bytes == null || bytes.isEmpty || _isDiagnosing) return;

    setState(() => _isDiagnosing = true);
    try {
      final service = ref.read(plantDoctorServiceProvider);
      final plantContext = _readCurrentPlantContext();
      final result = await service.diagnoseFromPhoto(
        imageBytes: bytes,
        plantContext: plantContext,
        symptomNotes: _photoNotesController.text.trim(),
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _aiResult = result;
      });
    } finally {
      if (mounted) setState(() => _isDiagnosing = false);
    }
  }

  Future<String?> _ensureSavedPhotoPath() async {
    if (_mode != _DoctorMode.leafPhotoAi) return null;
    if (_savedRelativePhotoPath != null) return _savedRelativePhotoPath;
    final bytes = _capturedBytes;
    if (bytes == null || bytes.isEmpty) return null;
    final storage = ref.read(photoStorageServiceProvider);
    final relative = await storage.savePhotoBytes(bytes, prefix: 'diagnosis');
    _savedRelativePhotoPath = relative;
    return relative;
  }

  Future<PlantSummary?> _resolveTargetPlant(
    List<PlantSummary> summaries,
  ) async {
    if (_selectedPlantId != null) {
      for (final s in summaries) {
        if (s.plant.id == _selectedPlantId) return s;
      }
    }

    if (summaries.isEmpty) {
      if (!mounted) return null;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Add a plant in My Plants first to save health history or care actions.',
            ),
          ),
        );
      return null;
    }

    if (summaries.length == 1) {
      final only = summaries.first;
      setState(() => _selectedPlantId = only.plant.id);
      return only;
    }

    final picked = await showModalBottomSheet<PlantSummary>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            LeafiaSpacing.pageMargin,
            0,
            LeafiaSpacing.pageMargin,
            LeafiaSpacing.gutterLg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select a Plant', style: LeafiaTypography.headlineMd),
              const SizedBox(height: LeafiaSpacing.gutterXs),
              const Text(
                'Choose which plant should receive this diagnosis action.',
                style: LeafiaTypography.bodySm,
              ),
              const SizedBox(height: LeafiaSpacing.gutterMd),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: summaries.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: LeafiaSpacing.gutterSm),
                  itemBuilder: (context, index) {
                    final item = summaries[index];
                    return Material(
                      color: context.leafia.surfaceCard,
                      borderRadius: LeafiaRadii.borderMd,
                      child: InkWell(
                        key: ValueKey('doctor-picker-plant-${item.plant.id}'),
                        borderRadius: LeafiaRadii.borderMd,
                        onTap: () => Navigator.of(sheetContext).pop(item),
                        child: Container(
                          padding: const EdgeInsets.all(
                            LeafiaSpacing.gutterMd,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: LeafiaRadii.borderMd,
                            border: Border.all(
                              color: context.leafia.outlineSubtle,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.eco_rounded,
                                color: context.leafia.forestGreen,
                                size: 20,
                              ),
                              const SizedBox(width: LeafiaSpacing.gutterSm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.plant.nickname,
                                      style: LeafiaTypography.titleMd,
                                    ),
                                    Text(
                                      '${item.plant.speciesName} • ${item.space.name}',
                                      style: LeafiaTypography.bodySm,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: context.leafia.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (picked != null && mounted) {
      setState(() => _selectedPlantId = picked.plant.id);
    }
    return picked;
  }

  String _composeSymptomSummary(PlantDiagnosisCandidate candidate) {
    if (_mode == _DoctorMode.leafPhotoAi) {
      final notes = _photoNotesController.text.trim();
      if (notes.isNotEmpty) return notes;
      return candidate.summary;
    }
    final parts = <String>[];
    if (_selectedSymptoms.isNotEmpty) {
      parts.add(_selectedSymptoms.join(', '));
    }
    final query = _symptomQuery.trim();
    if (query.isNotEmpty) {
      parts.add(query);
    }
    if (parts.isEmpty) return candidate.summary;
    return parts.join(' • ');
  }

  Future<void> _saveToHealthHistory(
    PlantDiagnosisCandidate candidate,
    List<PlantSummary> summaries,
  ) async {
    if (_isActionBusy) return;
    final target = await _resolveTargetPlant(summaries);
    if (target == null || !mounted) return;

    setState(() => _isActionBusy = true);
    try {
      HapticFeedback.mediumImpact();
      final savedPhotoPath = await _ensureSavedPhotoPath();
      final now = ref.read(todayClockProvider)();

      await ref
          .read(healthDiagnosesDaoProvider)
          .createDiagnosis(
            HealthDiagnosesCompanion.insert(
              plantId: target.plant.id,
              photoPath: Value(savedPhotoPath),
              symptomSummary: Value(_composeSymptomSummary(candidate)),
              diagnosisTitle: candidate.title,
              causeCategory: Value(candidate.causeCategory),
              severity: Value(candidate.severity),
              treatmentPlan: Value(candidate.formattedTreatmentPlan),
              status: const Value(HealthDiagnosisStatus.active),
              diagnosedAt: Value(now),
            ),
          );

      if (!mounted) return;
      setState(() => _savedCandidateIds.add(candidate.id));
      final router = GoRouter.maybeOf(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Saved "${candidate.title}" to ${target.plant.nickname}\'s health history',
            ),
            action: router != null
                ? SnackBarAction(
                    label: 'View',
                    textColor: context.leafia.sageTint,
                    onPressed: () => router.push('/plants/${target.plant.id}'),
                  )
                : null,
          ),
        );
    } finally {
      if (mounted) setState(() => _isActionBusy = false);
    }
  }

  Future<void> _startTreatmentSchedule(
    PlantDiagnosisCandidate candidate,
    List<PlantSummary> summaries,
  ) async {
    if (_isActionBusy) return;
    final target = await _resolveTargetPlant(summaries);
    if (target == null || !mounted) return;

    setState(() => _isActionBusy = true);
    try {
      HapticFeedback.mediumImpact();
      final now = ref.read(todayClockProvider)();
      final today = AdaptiveWateringScheduler.dateOnly(now);
      final intervalDays = candidate.recommendedTreatmentIntervalDays ?? 5;

      await ref
          .read(careDaoProvider)
          .createSchedule(
            CareSchedulesCompanion.insert(
              plantId: target.plant.id,
              taskType: CareTaskType.treatment,
              intervalDays: intervalDays,
              adaptiveEnabled: const Value(false),
              nextDueAt: today,
              customNote: Value('Treatment: ${candidate.title}'),
              isActive: const Value(true),
            ),
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Started every-${intervalDays}d treatment schedule for ${target.plant.nickname}',
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => _isActionBusy = false);
    }
  }

  Future<void> _quarantinePlant(List<PlantSummary> summaries) async {
    if (_isActionBusy) return;
    final target = await _resolveTargetPlant(summaries);
    if (target == null || !mounted) return;

    setState(() => _isActionBusy = true);
    try {
      HapticFeedback.mediumImpact();
      await ref
          .read(plantsDaoProvider)
          .updatePlantStatus(target.plant.id, PlantStatus.quarantined);

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('${target.plant.nickname} moved to Quarantine'),
          ),
        );
    } finally {
      if (mounted) setState(() => _isActionBusy = false);
    }
  }

  void _toggleStep(String stepKey) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_checkedSteps.contains(stepKey)) {
        _checkedSteps.remove(stepKey);
      } else {
        _checkedSteps.add(stepKey);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final config =
        ref.watch(openRouterConfigProvider).asData?.value ??
        const OpenRouterConfig();
    final summaries =
        ref.watch(plantSummariesStreamProvider).asData?.value ??
        const <PlantSummary>[];

    PlantSummary? selectedSummary;
    if (_selectedPlantId != null) {
      for (final s in summaries) {
        if (s.plant.id == _selectedPlantId) {
          selectedSummary = s;
          break;
        }
      }
    }

    final effectivePlantId = selectedSummary?.plant.id ?? _selectedPlantId;
    final passport = effectivePlantId != null
        ? ref.watch(plantPassportStreamProvider(effectivePlantId)).asData?.value
        : null;
    final recentLogs = effectivePlantId != null
        ? ref.watch(_doctorPlantCareLogsProvider(effectivePlantId)).asData?.value ??
              const <CareLog>[]
        : const <CareLog>[];
    final diagnoses = effectivePlantId != null
        ? ref.watch(_doctorPlantDiagnosesProvider(effectivePlantId)).asData?.value ??
              const <HealthDiagnose>[]
        : const <HealthDiagnose>[];

    final plantContext = _buildPlantDoctorContext(
      summary: selectedSummary,
      passport: passport,
      recentLogs: recentLogs,
      diagnoses: diagnoses,
    );

    final offlineCandidates = PlantDoctorService.diagnoseOffline(
      part: _filterByActivePart ? _activePart : null,
      symptoms: _selectedSymptoms,
      query: _symptomQuery,
      limit: 6,
    );

    final displayedCandidates = _mode == _DoctorMode.symptomChecker
        ? offlineCandidates
        : (_aiResult?.candidates ?? const <PlantDiagnosisCandidate>[]);

    final isSelectedQuarantined =
        (passport?.plant.status ?? selectedSummary?.plant.status) ==
        PlantStatus.quarantined;

    return Scaffold(
      backgroundColor: context.leafia.canvas,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Header
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterMd,
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterMd,
              ),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: 'Back',
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: const ValueKey('doctor-back-button'),
                          customBorder: const CircleBorder(),
                          onTap: _handleBack,
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: context.leafia.surfaceCard,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: context.leafia.outlineSubtle,
                                  ),
                                  boxShadow: context.leafia.pillShadow,
                                ),
                                child: Icon(
                                  Icons.arrow_back_rounded,
                                  size: 20,
                                  color: context.leafia.forestGreen,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: LeafiaSpacing.gutterSm),
                    const Expanded(
                      child: Text(
                        'Sick Plant Doctor',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LeafiaTypography.headlineMd,
                      ),
                    ),
                    _DoctorAiStatusPill(
                      hasApiKey: config.hasApiKey,
                      onTap: _openSettings,
                    ),
                  ],
                ),
              ),
            ),

            // Optional Plant Context Selector
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.pageMargin,
                0,
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterMd,
              ),
              sliver: SliverToBoxAdapter(
                child: _PlantContextSelectorCard(
                  summaries: summaries,
                  selectedPlantId: selectedSummary?.plant.id,
                  plantContext: plantContext,
                  isQuarantined: isSelectedQuarantined,
                  onSelectPlant: (plantId) {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedPlantId = plantId);
                  },
                ),
              ),
            ),

            // Mode Segmented Switch
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.pageMargin,
                0,
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterMd,
              ),
              sliver: SliverToBoxAdapter(
                child: _DoctorModeSwitch(
                  mode: _mode,
                  onChanged: (next) {
                    HapticFeedback.selectionClick();
                    setState(() => _mode = next);
                  },
                ),
              ),
            ),

            // Body Content
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.pageMargin,
                0,
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.section,
              ),
              sliver: SliverList.list(
                children: [
                  if (_mode == _DoctorMode.symptomChecker) ...[
                    _SymptomCheckerCard(
                      activePart: _activePart,
                      filterByActivePart: _filterByActivePart,
                      selectedSymptoms: _selectedSymptoms,
                      searchController: _symptomSearchController,
                      hasFilters:
                          _filterByActivePart ||
                          _selectedSymptoms.isNotEmpty ||
                          _symptomQuery.trim().isNotEmpty,
                      onSelectPart: (part) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _activePart = part;
                          _filterByActivePart = true;
                        });
                      },
                      onToggleSymptom: (tag) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          if (_selectedSymptoms.contains(tag)) {
                            _selectedSymptoms.remove(tag);
                          } else {
                            _selectedSymptoms.add(tag);
                          }
                        });
                      },
                      onSearchChanged: (value) {
                        setState(() => _symptomQuery = value);
                      },
                      onClear: () {
                        HapticFeedback.selectionClick();
                        _symptomSearchController.clear();
                        setState(() {
                          _filterByActivePart = false;
                          _selectedSymptoms.clear();
                          _symptomQuery = '';
                        });
                      },
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    Text(
                      'Likely Causes (${offlineCandidates.length})',
                      style: LeafiaTypography.tabular(
                        LeafiaTypography.headlineMd,
                      ),
                    ),
                  ] else ...[
                    if (!config.hasApiKey) ...[
                      _DoctorNoKeyBanner(
                        onOpenSettings: _openSettings,
                        onUseSymptomChecker: () {
                          HapticFeedback.selectionClick();
                          setState(() => _mode = _DoctorMode.symptomChecker);
                        },
                      ),
                      const SizedBox(height: LeafiaSpacing.gutterMd),
                    ],
                    _DoctorPhotoStageCard(
                      capturedBytes: _capturedBytes,
                      isDiagnosing: _isDiagnosing,
                      notesController: _photoNotesController,
                      onCaptureCamera: () =>
                          _pickAndDiagnose(ImageSource.camera),
                      onPickGallery: () =>
                          _pickAndDiagnose(ImageSource.gallery),
                      onRediagnose: _capturedBytes != null && !_isDiagnosing
                          ? _runPhotoDiagnosis
                          : null,
                    ),
                    if (_aiResult != null) ...[
                      const SizedBox(height: LeafiaSpacing.gutterLg),
                      _DoctorResultSourceHeader(
                        result: _aiResult!,
                        onSwitchToOffline: () {
                          HapticFeedback.selectionClick();
                          setState(() => _mode = _DoctorMode.symptomChecker);
                        },
                      ),
                    ],
                  ],

                  if (displayedCandidates.isNotEmpty) ...[
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    for (var i = 0; i < displayedCandidates.length; i++) ...[
                      _DiagnosisCandidateCard(
                        key: ValueKey('doctor-candidate-card-$i'),
                        index: i,
                        candidate: displayedCandidates[i],
                        checkedSteps: _checkedSteps,
                        isSaved: _savedCandidateIds.contains(
                          displayedCandidates[i].id,
                        ),
                        isPlantSelected: selectedSummary != null,
                        selectedPlantName: selectedSummary?.plant.nickname,
                        isPlantQuarantined: isSelectedQuarantined,
                        isBusy: _isActionBusy,
                        onToggleStep: _toggleStep,
                        onSaveToHealthHistory: () => _saveToHealthHistory(
                          displayedCandidates[i],
                          summaries,
                        ),
                        onStartTreatment: () => _startTreatmentSchedule(
                          displayedCandidates[i],
                          summaries,
                        ),
                        onQuarantine: () => _quarantinePlant(summaries),
                      ),
                      const SizedBox(height: LeafiaSpacing.gutterMd),
                    ],
                  ] else if (_mode == _DoctorMode.symptomChecker) ...[
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    Container(
                      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
                      decoration: BoxDecoration(
                        color: context.leafia.surfaceCard,
                        borderRadius: LeafiaRadii.borderXl,
                        border: Border.all(color: context.leafia.outlineSubtle),
                      ),
                      child: const Text(
                        'No ailments matched that exact combination. Try clearing a symptom tag or searching with a simpler keyword.',
                        textAlign: TextAlign.center,
                        style: LeafiaTypography.bodyMd,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DoctorAiStatusPill extends StatelessWidget {
  const _DoctorAiStatusPill({required this.hasApiKey, required this.onTap});

  final bool hasApiKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: hasApiKey
          ? 'OpenRouter AI ready, open settings'
          : 'Configure OpenRouter API key in settings',
      child: Material(
        color: hasApiKey ? context.leafia.sageTint : context.leafia.surfaceSubtle,
        borderRadius: LeafiaRadii.borderFull,
        child: InkWell(
          key: const ValueKey('doctor-ai-settings-pill'),
          borderRadius: LeafiaRadii.borderFull,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.gutterMd,
              vertical: LeafiaSpacing.gutterXs,
            ),
            decoration: BoxDecoration(
              borderRadius: LeafiaRadii.borderFull,
              border: Border.all(
                color: hasApiKey
                    ? context.leafia.sageBorder
                    : context.leafia.outlineSubtle,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  hasApiKey
                      ? Icons.auto_awesome_rounded
                      : Icons.vpn_key_outlined,
                  size: 15,
                  color: hasApiKey
                      ? context.leafia.forestGreen
                      : context.leafia.textMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  hasApiKey ? 'AI Ready' : 'Set Key',
                  style: LeafiaTypography.labelSm.copyWith(
                    color: hasApiKey
                        ? context.leafia.onSageTint
                        : context.leafia.onSurfaceSubtle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlantContextSelectorCard extends StatelessWidget {
  const _PlantContextSelectorCard({
    required this.summaries,
    required this.selectedPlantId,
    required this.plantContext,
    required this.isQuarantined,
    required this.onSelectPlant,
  });

  final List<PlantSummary> summaries;
  final int? selectedPlantId;
  final PlantDoctorContext? plantContext;
  final bool isQuarantined;
  final ValueChanged<int?> onSelectPlant;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('doctor-plant-context-card'),
      padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: context.leafia.outlineSubtle),
        boxShadow: context.leafia.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.local_florist_outlined,
                size: 18,
                color: context.leafia.forestGreen,
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              const Expanded(
                child: Text(
                  'Plant Context',
                  style: LeafiaTypography.labelLg,
                ),
              ),
              if (isQuarantined)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LeafiaSpacing.gutterSm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: context.leafia.terracottaTint,
                    borderRadius: LeafiaRadii.borderFull,
                  ),
                  child: Text(
                    'Quarantined',
                    style: LeafiaTypography.labelSm.copyWith(
                      fontSize: 11,
                      color: context.leafia.onTerracottaTint,
                    ),
                  ),
                )
              else
                Text(
                  selectedPlantId != null ? 'Linked' : 'Optional',
                  style: LeafiaTypography.labelSm.copyWith(
                    color: selectedPlantId != null
                        ? context.leafia.forestGreen
                        : context.leafia.textMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          if (summaries.isEmpty)
            const Text(
              'No plants saved yet. You can still run full offline symptom triage or AI leaf scans.',
              style: LeafiaTypography.bodySm,
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    key: const ValueKey('doctor-plant-chip-none'),
                    label: const Text('General Check'),
                    selected: selectedPlantId == null,
                    selectedColor: context.leafia.sageTint,
                    backgroundColor: context.leafia.surfaceSubtle,
                    side: BorderSide(
                      color: selectedPlantId == null
                          ? context.leafia.forestGreen
                          : context.leafia.outlineSubtle,
                    ),
                    labelStyle: LeafiaTypography.labelSm.copyWith(
                      color: selectedPlantId == null
                          ? context.leafia.onSageTint
                          : context.leafia.onSurfaceSubtle,
                    ),
                    showCheckmark: false,
                    onSelected: (_) => onSelectPlant(null),
                  ),
                  for (final summary in summaries) ...[
                    const SizedBox(width: LeafiaSpacing.gutterSm),
                    ChoiceChip(
                      key: ValueKey('doctor-plant-chip-${summary.plant.id}'),
                      label: Text(summary.plant.nickname),
                      selected: selectedPlantId == summary.plant.id,
                      selectedColor: context.leafia.sageTint,
                      backgroundColor: context.leafia.surfaceSubtle,
                      side: BorderSide(
                        color: selectedPlantId == summary.plant.id
                            ? context.leafia.forestGreen
                            : context.leafia.outlineSubtle,
                      ),
                      labelStyle: LeafiaTypography.labelSm.copyWith(
                        color: selectedPlantId == summary.plant.id
                            ? context.leafia.onSageTint
                            : context.leafia.onSurfaceSubtle,
                      ),
                      showCheckmark: false,
                      onSelected: (_) => onSelectPlant(summary.plant.id),
                    ),
                  ],
                ],
              ),
            ),
          if (plantContext != null) ...[
            const SizedBox(height: LeafiaSpacing.gutterSm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(LeafiaSpacing.gutterSm),
              decoration: BoxDecoration(
                color: context.leafia.surfaceSubtle,
                borderRadius: LeafiaRadii.borderMd,
              ),
              child: Wrap(
                spacing: LeafiaSpacing.gutterSm,
                runSpacing: LeafiaSpacing.gutterXs,
                children: [
                  if (plantContext!.spaceName != null)
                    _ContextPill(
                      icon: Icons.wb_sunny_outlined,
                      label: plantContext!.measuredLux != null
                          ? '${plantContext!.spaceName} • ${plantContext!.measuredLux} lux'
                          : '${plantContext!.spaceName} • ${plantContext!.lightLevel?.displayName ?? ''}',
                      tabular: plantContext!.measuredLux != null,
                    ),
                  if (plantContext!.potMaterial != null)
                    _ContextPill(
                      icon: Icons.inventory_2_outlined,
                      label: _formatPotLabel(plantContext!),
                      tabular: plantContext!.potSizeInches != null,
                    ),
                  if (plantContext!.soilMixName != null)
                    _ContextPill(
                      icon: Icons.grass_outlined,
                      label: plantContext!.soilMixName!,
                    ),
                  if (plantContext!.stillDampCount > 0)
                    _ContextPill(
                      icon: Icons.water_drop_outlined,
                      label:
                          '${plantContext!.stillDampCount} "Still Damp" snooze${plantContext!.stillDampCount == 1 ? '' : 's'}',
                      tabular: true,
                      highlightWarning: true,
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatPotLabel(PlantDoctorContext ctx) {
    final parts = <String>[ctx.potMaterial!.displayName];
    if (ctx.potSizeInches != null && ctx.potSizeInches! > 0) {
      final sz = ctx.potSizeInches!;
      final formatted = sz == sz.roundToDouble()
          ? sz.round().toString()
          : sz.toStringAsFixed(1);
      parts.add('$formatted in');
    }
    if (ctx.hasDrainage == false) {
      parts.add('No drainage');
    }
    return parts.join(' • ');
  }
}

class _ContextPill extends StatelessWidget {
  const _ContextPill({
    required this.icon,
    required this.label,
    this.tabular = false,
    this.highlightWarning = false,
  });

  final IconData icon;
  final String label;
  final bool tabular;
  final bool highlightWarning;

  @override
  Widget build(BuildContext context) {
    final baseStyle = LeafiaTypography.labelSm.copyWith(
      fontSize: 11,
      color: highlightWarning
          ? context.leafia.onWaterTint
          : context.leafia.onSurfaceSubtle,
    );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterSm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: highlightWarning
            ? context.leafia.waterTint
            : context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderFull,
        border: Border.all(
          color: highlightWarning
              ? context.leafia.waterBlue.withValues(alpha: 0.45)
              : context.leafia.outlineSubtle,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 12,
            color: highlightWarning
                ? context.leafia.waterBlueDeep
                : context.leafia.forestGreen,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: tabular ? LeafiaTypography.tabular(baseStyle) : baseStyle,
          ),
        ],
      ),
    );
  }
}

class _DoctorModeSwitch extends StatelessWidget {
  const _DoctorModeSwitch({required this.mode, required this.onChanged});

  final _DoctorMode mode;
  final ValueChanged<_DoctorMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderFull,
        border: Border.all(color: context.leafia.outlineSubtle),
        boxShadow: context.leafia.pillShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: _DoctorModeSegment(
              key: const ValueKey('doctor-mode-symptom'),
              label: 'Symptom Checker',
              icon: Icons.fact_check_outlined,
              selected: mode == _DoctorMode.symptomChecker,
              disableAnimations: disableAnimations,
              onTap: () => onChanged(_DoctorMode.symptomChecker),
            ),
          ),
          Expanded(
            child: _DoctorModeSegment(
              key: const ValueKey('doctor-mode-photo'),
              label: 'Leaf Photo AI',
              icon: Icons.camera_alt_outlined,
              selected: mode == _DoctorMode.leafPhotoAi,
              disableAnimations: disableAnimations,
              onTap: () => onChanged(_DoctorMode.leafPhotoAi),
            ),
          ),
        ],
      ),
    );
  }
}

class _DoctorModeSegment extends StatelessWidget {
  const _DoctorModeSegment({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.disableAnimations,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool disableAnimations;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        borderRadius: LeafiaRadii.borderFull,
        onTap: onTap,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : LeafiaMotion.tapPressDuration,
          curve: LeafiaMotion.tapPressCurve,
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(
            horizontal: LeafiaSpacing.gutterMd,
            vertical: LeafiaSpacing.gutterSm,
          ),
          decoration: BoxDecoration(
            color: selected ? context.leafia.forestGreen : Colors.transparent,
            borderRadius: LeafiaRadii.borderFull,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? context.leafia.onForestGreen
                    : context.leafia.textMuted,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LeafiaTypography.labelSm.copyWith(
                    color: selected
                        ? context.leafia.onForestGreen
                        : context.leafia.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SymptomCheckerCard extends StatelessWidget {
  const _SymptomCheckerCard({
    required this.activePart,
    required this.filterByActivePart,
    required this.selectedSymptoms,
    required this.searchController,
    required this.hasFilters,
    required this.onSelectPart,
    required this.onToggleSymptom,
    required this.onSearchChanged,
    required this.onClear,
  });

  final AffectedPart activePart;
  final bool filterByActivePart;
  final Set<String> selectedSymptoms;
  final TextEditingController searchController;
  final bool hasFilters;
  final ValueChanged<AffectedPart> onSelectPart;
  final ValueChanged<String> onToggleSymptom;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('doctor-symptom-checker-card'),
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: context.leafia.outlineSubtle),
        boxShadow: context.leafia.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Guided Symptom Triage',
                      style: LeafiaTypography.titleMd,
                    ),
                    Text(
                      '100% offline • 26 indoor diseases, pests & care stresses',
                      style: LeafiaTypography.bodySm,
                    ),
                  ],
                ),
              ),
              if (hasFilters)
                TextButton(
                  key: const ValueKey('doctor-symptom-clear-button'),
                  onPressed: onClear,
                  child: const Text('Clear'),
                ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          TextField(
            key: const ValueKey('doctor-symptom-search-field'),
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText:
                  'Search symptoms or pests (e.g. webbing, yellow leaves, gnats)',
              prefixIcon: Icon(
                Icons.search_rounded,
                color: context.leafia.forestGreen,
              ),
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          const Text('Affected Area', style: LeafiaTypography.labelSm),
          const SizedBox(height: LeafiaSpacing.gutterXs),
          Wrap(
            spacing: LeafiaSpacing.gutterXs,
            runSpacing: LeafiaSpacing.gutterXs,
            children: AffectedPart.values.map((part) {
              final selected = activePart == part;
              return ChoiceChip(
                key: ValueKey('doctor-part-${part.name}'),
                label: Text(part.displayName),
                selected: selected,
                selectedColor: context.leafia.sageTint,
                backgroundColor: context.leafia.surfaceSubtle,
                side: BorderSide(
                  color: selected
                      ? context.leafia.forestGreen
                      : context.leafia.outlineSubtle,
                ),
                labelStyle: LeafiaTypography.labelSm.copyWith(
                  color: selected
                      ? context.leafia.onSageTint
                      : context.leafia.onSurfaceSubtle,
                ),
                showCheckmark: false,
                onSelected: (_) => onSelectPart(part),
              );
            }).toList(),
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Symptoms — ${activePart.displayName}',
                  style: LeafiaTypography.labelSm,
                ),
              ),
              if (selectedSymptoms.isNotEmpty)
                Text(
                  '${selectedSymptoms.length} selected',
                  style: LeafiaTypography.tabular(
                    LeafiaTypography.labelSm,
                  ).copyWith(color: context.leafia.forestGreen),
                ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterXs),
          Wrap(
            spacing: LeafiaSpacing.gutterXs,
            runSpacing: LeafiaSpacing.gutterXs,
            children: activePart.symptomTags.map((tag) {
              final selected = selectedSymptoms.contains(tag);
              return FilterChip(
                key: ValueKey('doctor-symptom-${_slugifyKey(tag)}'),
                label: Text(tag),
                selected: selected,
                selectedColor: context.leafia.terracottaTint,
                backgroundColor: context.leafia.surfaceSubtle,
                checkmarkColor: context.leafia.terracottaDeep,
                side: BorderSide(
                  color: selected
                      ? context.leafia.terracottaClay
                      : context.leafia.outlineSubtle,
                ),
                labelStyle: LeafiaTypography.labelSm.copyWith(
                  color: selected
                      ? context.leafia.onTerracottaTint
                      : context.leafia.onSurfaceSubtle,
                ),
                onSelected: (_) => onToggleSymptom(tag),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _DoctorNoKeyBanner extends StatelessWidget {
  const _DoctorNoKeyBanner({
    required this.onOpenSettings,
    required this.onUseSymptomChecker,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onUseSymptomChecker;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('doctor-no-key-banner'),
      padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
      decoration: BoxDecoration(
        color: context.leafia.sageTint,
        borderRadius: LeafiaRadii.borderLg,
        border: Border.all(color: context.leafia.sageBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: context.leafia.forestGreen,
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: Text(
                  'Optional OpenRouter API key not configured',
                  style: LeafiaTypography.labelLg.copyWith(
                    color: context.leafia.onSageTint,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Add a free OpenRouter key in Settings for AI visual leaf diagnosis, or diagnose 100% offline with the built-in Symptom Checker.',
            style: LeafiaTypography.bodySm.copyWith(
              color: context.leafia.onSageTint,
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterXs,
            children: [
              TactileButton(
                label: 'Open Settings',
                compact: true,
                backgroundColor: context.leafia.forestGreen,
                foregroundColor: context.leafia.onForestGreen,
                lipColor: context.leafia.forestGreenLip,
                onPressed: onOpenSettings,
              ),
              TactileButton.subtle(
                label: 'Use Symptom Checker',
                compact: true,
                onPressed: onUseSymptomChecker,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DoctorPhotoStageCard extends StatelessWidget {
  const _DoctorPhotoStageCard({
    required this.capturedBytes,
    required this.isDiagnosing,
    required this.notesController,
    required this.onCaptureCamera,
    required this.onPickGallery,
    required this.onRediagnose,
  });

  final Uint8List? capturedBytes;
  final bool isDiagnosing;
  final TextEditingController notesController;
  final VoidCallback onCaptureCamera;
  final VoidCallback onPickGallery;
  final VoidCallback? onRediagnose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: context.leafia.outlineSubtle),
        boxShadow: context.leafia.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: LeafiaRadii.borderLg,
            child: SizedBox(
              height: 220,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (capturedBytes != null)
                    Image.memory(
                      capturedBytes!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const _DoctorPhotoPlaceholder(
                        label: 'Leaf photo captured • Ready for diagnosis',
                      ),
                    )
                  else
                    const _DoctorPhotoPlaceholder(
                      label:
                          'Snap a crisp close-up of affected leaves, stems, or soil',
                    ),
                  if (isDiagnosing) const _BotanicalDiagnosisOverlay(),
                ],
              ),
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          TextField(
            key: const ValueKey('doctor-photo-notes-field'),
            controller: notesController,
            decoration: InputDecoration(
              hintText:
                  'Optional symptom notes (e.g. sticky leaves, soil stayed wet)',
              prefixIcon: Icon(
                Icons.notes_rounded,
                size: 18,
                color: context.leafia.textMuted,
              ),
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          Row(
            children: [
              Expanded(
                child: TactileButton(
                  key: const ValueKey('doctor-take-photo-button'),
                  label: 'Take Photo',
                  icon: Icons.camera_alt_rounded,
                  backgroundColor: context.leafia.forestGreen,
                  foregroundColor: context.leafia.onForestGreen,
                  lipColor: context.leafia.forestGreenLip,
                  expand: true,
                  onPressed: isDiagnosing ? null : onCaptureCamera,
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: TactileButton(
                  key: const ValueKey('doctor-gallery-button'),
                  label: 'Gallery',
                  icon: Icons.photo_library_outlined,
                  backgroundColor: context.leafia.waterBlueDeep,
                  foregroundColor: context.leafia.onWaterBlueDeep,
                  lipColor: context.leafia.waterBlueLip,
                  expand: true,
                  onPressed: isDiagnosing ? null : onPickGallery,
                ),
              ),
            ],
          ),
          if (onRediagnose != null) ...[
            const SizedBox(height: LeafiaSpacing.gutterSm),
            TactileButton.subtle(
              key: const ValueKey('doctor-rediagnose-button'),
              label: 'Re-diagnose Photo',
              icon: Icons.refresh_rounded,
              compact: true,
              expand: true,
              onPressed: onRediagnose,
            ),
          ],
        ],
      ),
    );
  }
}

class _DoctorPhotoPlaceholder extends StatelessWidget {
  const _DoctorPhotoPlaceholder({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: context.leafia.sageTint),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: context.leafia.surfaceCard,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.leafia.sageBorder),
                ),
                child: Icon(
                  Icons.healing_rounded,
                  size: 30,
                  color: context.leafia.forestGreen,
                ),
              ),
              const SizedBox(height: LeafiaSpacing.gutterMd),
              Text(
                label,
                textAlign: TextAlign.center,
                style: LeafiaTypography.bodyMd.copyWith(
                  color: context.leafia.onSageTint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BotanicalDiagnosisOverlay extends StatefulWidget {
  const _BotanicalDiagnosisOverlay();

  @override
  State<_BotanicalDiagnosisOverlay> createState() =>
      _BotanicalDiagnosisOverlayState();
}

class _BotanicalDiagnosisOverlayState extends State<_BotanicalDiagnosisOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.leafia.onCanvas.withValues(alpha: 0.45),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _DoctorScanLinePainter(
                  progress: _controller.value,
                  lineColor: context.leafia.sageTint,
                  glowColor: context.leafia.forestGreen,
                ),
              ),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LeafiaSpacing.gutterLg,
                    vertical: LeafiaSpacing.gutterSm,
                  ),
                  decoration: BoxDecoration(
                    color: context.leafia.surfaceCard,
                    borderRadius: LeafiaRadii.borderFull,
                    boxShadow: context.leafia.cardShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: context.leafia.forestGreen,
                        ),
                      ),
                      SizedBox(width: LeafiaSpacing.gutterSm),
                      Text(
                        'Diagnosing foliage…',
                        style: LeafiaTypography.labelLg,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DoctorScanLinePainter extends CustomPainter {
  const _DoctorScanLinePainter({
    required this.progress,
    required this.lineColor,
    required this.glowColor,
  });

  final double progress;
  final Color lineColor;
  final Color glowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final y = 16 + (size.height - 32) * progress;
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5;
    canvas.drawLine(Offset(16, y), Offset(size.width - 16, y), linePaint);

    final glowPaint = Paint()
      ..color = glowColor.withValues(alpha: 0.25)
      ..strokeWidth = 10;
    canvas.drawLine(Offset(16, y), Offset(size.width - 16, y), glowPaint);
  }

  @override
  bool shouldRepaint(covariant _DoctorScanLinePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.glowColor != glowColor;
  }
}

class _DoctorResultSourceHeader extends StatelessWidget {
  const _DoctorResultSourceHeader({
    required this.result,
    required this.onSwitchToOffline,
  });

  final PlantDiagnosisResult result;
  final VoidCallback onSwitchToOffline;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (result.fallbackReason != null) ...[
          Container(
            key: const ValueKey('doctor-fallback-banner'),
            padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
            decoration: BoxDecoration(
              color: context.leafia.terracottaTint,
              borderRadius: LeafiaRadii.borderLg,
              border: Border.all(color: context.leafia.terracottaClay),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 18,
                      color: context.leafia.terracottaDeep,
                    ),
                    const SizedBox(width: LeafiaSpacing.gutterSm),
                    Expanded(
                      child: Text(
                        result.fallbackReason!,
                        style: LeafiaTypography.bodySm.copyWith(
                          color: context.leafia.onTerracottaTint,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: LeafiaSpacing.gutterSm),
                TactileButton.subtle(
                  label: 'Refine with Symptom Checker',
                  compact: true,
                  onPressed: onSwitchToOffline,
                ),
              ],
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                result.isFromAi
                    ? 'AI Visual Diagnosis'
                    : 'Offline Diagnostic Suggestions',
                style: LeafiaTypography.headlineMd,
              ),
            ),
            if (result.modelUsed != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.gutterSm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: context.leafia.sageTint,
                  borderRadius: LeafiaRadii.borderFull,
                ),
                child: Text(
                  result.modelUsed!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LeafiaTypography.labelSm.copyWith(
                    fontSize: 11,
                    color: context.leafia.onSageTint,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DiagnosisCandidateCard extends StatelessWidget {
  const _DiagnosisCandidateCard({
    super.key,
    required this.index,
    required this.candidate,
    required this.checkedSteps,
    required this.isSaved,
    required this.isPlantSelected,
    required this.selectedPlantName,
    required this.isPlantQuarantined,
    required this.isBusy,
    required this.onToggleStep,
    required this.onSaveToHealthHistory,
    required this.onStartTreatment,
    required this.onQuarantine,
  });

  final int index;
  final PlantDiagnosisCandidate candidate;
  final Set<String> checkedSteps;
  final bool isSaved;
  final bool isPlantSelected;
  final String? selectedPlantName;
  final bool isPlantQuarantined;
  final bool isBusy;
  final ValueChanged<String> onToggleStep;
  final VoidCallback onSaveToHealthHistory;
  final VoidCallback onStartTreatment;
  final VoidCallback onQuarantine;

  @override
  Widget build(BuildContext context) {
    final severityStyle = _severityVisuals(candidate.severity, context.leafia);

    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(
          color: index == 0
              ? context.leafia.forestGreen.withValues(alpha: 0.4)
              : context.leafia.outlineSubtle,
        ),
        boxShadow: context.leafia.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title, rank & confidence header
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.gutterSm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: index == 0
                      ? context.leafia.forestGreen
                      : context.leafia.surfaceSubtle,
                  borderRadius: LeafiaRadii.borderFull,
                ),
                child: Text(
                  '#${index + 1}',
                  style: LeafiaTypography.tabular(LeafiaTypography.labelSm)
                      .copyWith(
                        color: index == 0
                            ? context.leafia.onForestGreen
                            : context.leafia.onSurfaceSubtle,
                      ),
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(candidate.title, style: LeafiaTypography.titleMd),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: LeafiaSpacing.gutterXs,
                      runSpacing: LeafiaSpacing.gutterXs,
                      children: [
                        Container(
                          key: ValueKey('doctor-severity-badge-$index'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: LeafiaSpacing.gutterSm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: severityStyle.bg,
                            borderRadius: LeafiaRadii.borderFull,
                            border: Border.all(color: severityStyle.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                severityStyle.icon,
                                size: 12,
                                color: severityStyle.fg,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${severityStyle.label} Severity',
                                style: LeafiaTypography.labelSm.copyWith(
                                  fontSize: 11,
                                  color: severityStyle.fg,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: LeafiaSpacing.gutterSm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: context.leafia.surfaceSubtle,
                            borderRadius: LeafiaRadii.borderFull,
                          ),
                          child: Text(
                            _formatCategoryLabel(candidate.causeCategory),
                            style: LeafiaTypography.labelSm.copyWith(
                              fontSize: 11,
                              color: context.leafia.onSurfaceSubtle,
                            ),
                          ),
                        ),
                        if (candidate.recommendedTreatmentIntervalDays != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: LeafiaSpacing.gutterSm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: context.leafia.waterTint,
                              borderRadius: LeafiaRadii.borderFull,
                            ),
                            child: Text(
                              'Every ${candidate.recommendedTreatmentIntervalDays}d',
                              style: LeafiaTypography.tabular(
                                LeafiaTypography.labelSm,
                              ).copyWith(
                                fontSize: 11,
                                color: context.leafia.onWaterTint,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Container(
                key: ValueKey('doctor-confidence-badge-$index'),
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.gutterSm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: context.leafia.sageTint,
                  borderRadius: LeafiaRadii.borderFull,
                ),
                child: Text(
                  '${candidate.confidencePercent}%',
                  style: LeafiaTypography.tabular(
                    LeafiaTypography.labelSm,
                  ).copyWith(color: context.leafia.onSageTint),
                ),
              ),
            ],
          ),

          if (candidate.recommendQuarantine) ...[
            const SizedBox(height: LeafiaSpacing.gutterSm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: LeafiaSpacing.gutterMd,
                vertical: LeafiaSpacing.gutterSm,
              ),
              decoration: BoxDecoration(
                color: context.leafia.terracottaTint,
                borderRadius: LeafiaRadii.borderMd,
                border: Border.all(
                  color: context.leafia.terracottaClay.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: context.leafia.terracottaDeep,
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  Expanded(
                    child: Text(
                      'Contagious risk — isolate from neighboring plants until cleared.',
                      style: LeafiaTypography.labelSm.copyWith(
                        color: context.leafia.onTerracottaTint,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: LeafiaSpacing.gutterMd),
          Text(candidate.summary, style: LeafiaTypography.bodyMd),

          // Treatment Checklist
          if (candidate.treatmentSteps.isNotEmpty) ...[
            const SizedBox(height: LeafiaSpacing.gutterMd),
            const Text('Treatment Checklist', style: LeafiaTypography.labelLg),
            const SizedBox(height: LeafiaSpacing.gutterXs),
            for (var s = 0; s < candidate.treatmentSteps.length; s++) ...[
              _TreatmentStepTile(
                key: ValueKey('doctor-treatment-step-$index-$s'),
                stepNumber: s + 1,
                text: candidate.treatmentSteps[s],
                checked: checkedSteps.contains('${candidate.id}:$s'),
                onTap: () => onToggleStep('${candidate.id}:$s'),
              ),
              if (s < candidate.treatmentSteps.length - 1)
                const SizedBox(height: LeafiaSpacing.gutterXs),
            ],
          ],

          // Prevention Advice
          if (candidate.preventionAdvice.trim().isNotEmpty) ...[
            const SizedBox(height: LeafiaSpacing.gutterMd),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
              decoration: BoxDecoration(
                color: context.leafia.surfaceSubtle,
                borderRadius: LeafiaRadii.borderMd,
                border: Border.all(color: context.leafia.outlineSubtle),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.shield_outlined,
                      size: 16,
                      color: context.leafia.forestGreen,
                    ),
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Prevention',
                          style: LeafiaTypography.labelSm,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          candidate.preventionAdvice,
                          style: LeafiaTypography.bodySm.copyWith(
                            color: context.leafia.onSurfaceSubtle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: LeafiaSpacing.gutterMd),

          // 1-Tap Actions
          if (isPlantSelected && selectedPlantName != null)
            Padding(
              padding: const EdgeInsets.only(bottom: LeafiaSpacing.gutterXs),
              child: Text(
                'Actions for $selectedPlantName',
                style: LeafiaTypography.bodySm,
              ),
            ),
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterXs,
            children: [
              TactileButton(
                key: ValueKey('doctor-save-diagnosis-$index'),
                label: isSaved ? 'Saved to History' : 'Save to Health History',
                icon: isSaved
                    ? Icons.check_circle_outline_rounded
                    : Icons.assignment_turned_in_outlined,
                compact: true,
                backgroundColor: context.leafia.forestGreen,
                foregroundColor: context.leafia.onForestGreen,
                lipColor: context.leafia.forestGreenLip,
                onPressed: isBusy ? null : onSaveToHealthHistory,
              ),
              TactileButton(
                key: ValueKey('doctor-start-treatment-$index'),
                label: 'Start Treatment',
                icon: Icons.event_repeat_rounded,
                compact: true,
                backgroundColor: context.leafia.waterBlueDeep,
                foregroundColor: context.leafia.onWaterBlueDeep,
                lipColor: context.leafia.waterBlueLip,
                onPressed: isBusy ? null : onStartTreatment,
              ),
              if (candidate.recommendQuarantine)
                TactileButton(
                  key: ValueKey('doctor-quarantine-$index'),
                  label: isPlantQuarantined ? 'Quarantined' : 'Quarantine',
                  icon: Icons.shield_outlined,
                  compact: true,
                  backgroundColor: context.leafia.terracottaDeep,
                  foregroundColor: context.leafia.onTerracottaDeep,
                  lipColor: context.leafia.terracottaLip,
                  onPressed: isBusy ? null : onQuarantine,
                )
              else
                TactileButton.subtle(
                  key: ValueKey('doctor-quarantine-$index'),
                  label: isPlantQuarantined ? 'Quarantined' : 'Quarantine',
                  icon: Icons.shield_outlined,
                  compact: true,
                  onPressed: isBusy ? null : onQuarantine,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TreatmentStepTile extends StatelessWidget {
  const _TreatmentStepTile({
    super.key,
    required this.stepNumber,
    required this.text,
    required this.checked,
    required this.onTap,
  });

  final int stepNumber;
  final String text;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      checked: checked,
      label: 'Step $stepNumber: $text',
      child: Material(
        color: checked ? context.leafia.sageTint : context.leafia.surfaceSubtle,
        borderRadius: LeafiaRadii.borderMd,
        child: InkWell(
          borderRadius: LeafiaRadii.borderMd,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.gutterMd,
              vertical: LeafiaSpacing.gutterSm,
            ),
            decoration: BoxDecoration(
              borderRadius: LeafiaRadii.borderMd,
              border: Border.all(
                color: checked
                    ? context.leafia.sageBorder
                    : context.leafia.outlineSubtle,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    checked
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 18,
                    color: checked
                        ? context.leafia.forestGreen
                        : context.leafia.textMuted,
                  ),
                ),
                const SizedBox(width: LeafiaSpacing.gutterSm),
                Expanded(
                  child: Text(
                    '$stepNumber. $text',
                    style: LeafiaTypography.tabular(LeafiaTypography.bodySm)
                        .copyWith(
                          color: checked
                              ? context.leafia.onSageTint
                              : context.leafia.onSurfaceCard,
                          decoration: checked
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

({Color bg, Color fg, Color border, IconData icon, String label})
_severityVisuals(String severity, LeafiaPalette palette) {
  return switch (severity.trim().toLowerCase()) {
    'high' || 'severe' || 'critical' => (
      bg: palette.terracottaTint,
      fg: palette.onTerracottaTint,
      border: palette.terracottaClay,
      icon: Icons.priority_high_rounded,
      label: 'High',
    ),
    'low' || 'mild' => (
      bg: palette.sageTint,
      fg: palette.onSageTint,
      border: palette.sageBorder,
      icon: Icons.check_circle_outline_rounded,
      label: 'Low',
    ),
    _ => (
      bg: palette.surfaceSubtle,
      fg: palette.onSurfaceCard,
      border: palette.sunAmber,
      icon: Icons.info_outline_rounded,
      label: 'Moderate',
    ),
  };
}

String _formatCategoryLabel(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return 'General';
  return trimmed[0].toUpperCase() + trimmed.substring(1);
}

String _slugifyKey(String raw) {
  return raw
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');
}
