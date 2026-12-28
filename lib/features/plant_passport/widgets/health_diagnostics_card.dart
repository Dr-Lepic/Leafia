import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/daos/plants_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:material_ui/material_ui.dart';

/// Reactive stream of logged health diagnoses for a plant (newest first).
final plantHealthDiagnosesStreamProvider =
    StreamProvider.family<List<HealthDiagnose>, int>((ref, plantId) {
      return ref
          .watch(healthDiagnosesDaoProvider)
          .watchDiagnosesForPlant(plantId);
    });

/// Plant Passport section showing active & past health diagnoses, recovery
/// status controls, 1-tap treatment schedule creation, quarantine toggles,
/// and quick entry points to the Sick Plant Doctor and AI Botanist.
class HealthDiagnosticsCard extends ConsumerWidget {
  const HealthDiagnosticsCard({super.key, required this.data});

  final PlantPassportData data;

  Future<void> _updateStatus(
    BuildContext context,
    WidgetRef ref,
    HealthDiagnose diagnosis,
    HealthDiagnosisStatus nextStatus,
  ) async {
    if (diagnosis.status == nextStatus) return;
    HapticFeedback.selectionClick();
    final now = ref.read(todayClockProvider)();
    await ref
        .read(healthDiagnosesDaoProvider)
        .updateDiagnosisStatus(
          diagnosis.id,
          nextStatus,
          resolvedAt: nextStatus == HealthDiagnosisStatus.recovered
              ? now
              : null,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '${diagnosis.diagnosisTitle} marked as ${nextStatus.displayName}',
          ),
        ),
      );
  }

  Future<void> _confirmDeleteDiagnosis(
    BuildContext context,
    WidgetRef ref,
    HealthDiagnose diagnosis,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.leafia.surfaceCard,
        title: const Text(
          'Delete Diagnosis?',
          style: LeafiaTypography.headlineMd,
        ),
        content: Text(
          'Remove "${diagnosis.diagnosisTitle}" from ${data.plant.nickname}\'s health history? This cannot be undone.',
          style: LeafiaTypography.bodyMd,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Delete',
              style: LeafiaTypography.labelLg.copyWith(
                color: context.leafia.terracottaDeep,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await ref.read(healthDiagnosesDaoProvider).deleteDiagnosis(diagnosis.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Removed "${diagnosis.diagnosisTitle}" from health history',
          ),
        ),
      );
  }

  Future<void> _startTreatmentSchedule(
    BuildContext context,
    WidgetRef ref,
    HealthDiagnose diagnosis,
  ) async {
    HapticFeedback.mediumImpact();
    final now = ref.read(todayClockProvider)();
    final today = AdaptiveWateringScheduler.dateOnly(now);
    final intervalDays = _recommendedTreatmentIntervalDays(diagnosis.severity);

    await ref
        .read(careDaoProvider)
        .createSchedule(
          CareSchedulesCompanion.insert(
            plantId: data.plant.id,
            taskType: CareTaskType.treatment,
            intervalDays: intervalDays,
            adaptiveEnabled: const Value(false),
            nextDueAt: today,
            customNote: Value('Treatment: ${diagnosis.diagnosisTitle}'),
            isActive: const Value(true),
          ),
        );

    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Started every-${intervalDays}d treatment schedule for ${diagnosis.diagnosisTitle}',
          ),
        ),
      );
  }

  Future<void> _toggleQuarantine(BuildContext context, WidgetRef ref) async {
    HapticFeedback.mediumImpact();
    final isCurrentlyQuarantined =
        data.plant.status == PlantStatus.quarantined;
    final nextStatus = isCurrentlyQuarantined
        ? PlantStatus.thriving
        : PlantStatus.quarantined;

    await ref
        .read(plantsDaoProvider)
        .updatePlantStatus(data.plant.id, nextStatus);

    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            isCurrentlyQuarantined
                ? 'Cleared quarantine for ${data.plant.nickname}'
                : '${data.plant.nickname} moved to Quarantine',
          ),
        ),
      );
  }

  int _recommendedTreatmentIntervalDays(String severity) {
    return switch (severity.trim().toLowerCase()) {
      'high' || 'severe' || 'critical' => 3,
      'moderate' || 'medium' => 5,
      _ => 7,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plant = data.plant;
    final diagnosesAsync = ref.watch(
      plantHealthDiagnosesStreamProvider(plant.id),
    );
    final diagnoses = diagnosesAsync.asData?.value ?? const <HealthDiagnose>[];
    final activeCount = diagnoses
        .where((d) => d.status == HealthDiagnosisStatus.active)
        .length;
    final monitoringCount = diagnoses
        .where((d) => d.status == HealthDiagnosisStatus.monitoring)
        .length;
    final isQuarantined = plant.status == PlantStatus.quarantined;

    void openDoctor() {
      context.push('/tools/doctor?plantId=${plant.id}');
    }

    void openBotanist() {
      context.push('/tools/botanist?plantId=${plant.id}');
    }

    final (badgeBg, badgeFg, badgeText) = activeCount > 0
        ? (
            context.leafia.terracottaTint,
            context.leafia.onTerracottaTint,
            '$activeCount active',
          )
        : monitoringCount > 0
        ? (
            context.leafia.surfaceSubtle,
            context.leafia.onSurfaceCard,
            '$monitoringCount monitoring',
          )
        : (context.leafia.sageTint, context.leafia.onSageTint, '0 active');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterSm,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Flexible(
                    child: Text(
                      'Health & Diagnostics',
                      style: LeafiaTypography.headlineMd,
                    ),
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  Container(
                    key: const ValueKey('health-active-count-badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: LeafiaSpacing.gutterSm,
                      vertical: LeafiaSpacing.gutterXs,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: LeafiaRadii.borderFull,
                      border: monitoringCount > 0 && activeCount == 0
                          ? Border.all(color: context.leafia.sunAmber)
                          : null,
                    ),
                    child: Text(
                      badgeText,
                      style: LeafiaTypography.tabular(
                        LeafiaTypography.labelSm,
                      ).copyWith(color: badgeFg),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: LeafiaSpacing.gutterSm,
                runSpacing: LeafiaSpacing.gutterXs,
                children: [
                  TactileButton(
                    key: const ValueKey('health-diagnose-button'),
                    label: 'Diagnose',
                    icon: Icons.healing_rounded,
                    compact: true,
                    backgroundColor: context.leafia.terracottaTint,
                    foregroundColor: context.leafia.onTerracottaTint,
                    borderColor: context.leafia.terracottaClay.withValues(
                      alpha: 0.35,
                    ),
                    onPressed: openDoctor,
                  ),
                  TactileButton(
                    key: const ValueKey('health-ask-botanist-button'),
                    label: 'Ask Botanist',
                    icon: Icons.auto_awesome_rounded,
                    compact: true,
                    backgroundColor: context.leafia.sageTint,
                    foregroundColor: context.leafia.onSageTint,
                    borderColor: context.leafia.sageBorder,
                    onPressed: openBotanist,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: LeafiaSpacing.gutterMd),
        if (diagnosesAsync.hasError)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
            decoration: BoxDecoration(
              color: context.leafia.surfaceCard,
              borderRadius: LeafiaRadii.borderXl,
              border: context.leafia.cardBorder,
              boxShadow: context.leafia.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Could not load health history right now. Please try again.',
                  style: LeafiaTypography.bodySm.copyWith(
                    color: context.leafia.terracottaDeep,
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterSm),
                TactileButton.subtle(
                  label: 'Retry',
                  icon: Icons.refresh_rounded,
                  compact: true,
                  onPressed: () => ref.invalidate(
                    plantHealthDiagnosesStreamProvider(plant.id),
                  ),
                ),
              ],
            ),
          )
        else if (diagnoses.isEmpty)
          _EmptyHealthState(
            plantName: plant.nickname,
            onOpenDoctor: openDoctor,
            onOpenBotanist: openBotanist,
          )
        else
          Column(
            children: [
              for (var i = 0; i < diagnoses.length; i++) ...[
                _HealthDiagnosisItem(
                  key: ValueKey('health-diagnosis-card-${diagnoses[i].id}'),
                  diagnosis: diagnoses[i],
                  isFirst: i == 0,
                  isPlantQuarantined: isQuarantined,
                  onSelectStatus: (status) =>
                      _updateStatus(context, ref, diagnoses[i], status),
                  onDelete: () =>
                      _confirmDeleteDiagnosis(context, ref, diagnoses[i]),
                  onStartTreatmentSchedule: () =>
                      _startTreatmentSchedule(context, ref, diagnoses[i]),
                  onToggleQuarantine: () => _toggleQuarantine(context, ref),
                ),
                if (i < diagnoses.length - 1)
                  const SizedBox(height: LeafiaSpacing.gutterMd),
              ],
            ],
          ),
      ],
    );
  }
}

class _EmptyHealthState extends StatelessWidget {
  const _EmptyHealthState({
    required this.plantName,
    required this.onOpenDoctor,
    required this.onOpenBotanist,
  });

  final String plantName;
  final VoidCallback onOpenDoctor;
  final VoidCallback onOpenBotanist;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('health-empty-state'),
      width: double.infinity,
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        boxShadow: context.leafia.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: context.leafia.sageTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.health_and_safety_outlined,
                  color: context.leafia.forestGreen,
                  size: 22,
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'No health issues logged',
                      style: LeafiaTypography.titleMd,
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterXs),
                    Text(
                      '$plantName has a clean bill of health. Spot yellowing leaves, pests, or droop? Run an offline check or ask the AI Botanist.',
                      style: LeafiaTypography.bodySm,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterSm,
            children: [
              TactileButton(
                key: const ValueKey('health-empty-doctor-button'),
                label: 'Sick Plant Doctor',
                icon: Icons.medical_services_outlined,
                compact: true,
                backgroundColor: context.leafia.forestGreen,
                foregroundColor: context.leafia.onForestGreen,
                lipColor: context.leafia.forestGreenLip,
                onPressed: onOpenDoctor,
              ),
              TactileButton.subtle(
                key: const ValueKey('health-empty-botanist-button'),
                label: 'Ask AI Botanist',
                icon: Icons.chat_bubble_outline_rounded,
                compact: true,
                onPressed: onOpenBotanist,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HealthDiagnosisItem extends StatefulWidget {
  const _HealthDiagnosisItem({
    super.key,
    required this.diagnosis,
    required this.isFirst,
    required this.isPlantQuarantined,
    required this.onSelectStatus,
    required this.onDelete,
    required this.onStartTreatmentSchedule,
    required this.onToggleQuarantine,
  });

  final HealthDiagnose diagnosis;
  final bool isFirst;
  final bool isPlantQuarantined;
  final ValueChanged<HealthDiagnosisStatus> onSelectStatus;
  final VoidCallback onDelete;
  final VoidCallback onStartTreatmentSchedule;
  final VoidCallback onToggleQuarantine;

  @override
  State<_HealthDiagnosisItem> createState() => _HealthDiagnosisItemState();
}

class _HealthDiagnosisItemState extends State<_HealthDiagnosisItem> {
  late bool _treatmentExpanded;

  @override
  void initState() {
    super.initState();
    _treatmentExpanded =
        widget.isFirst &&
        widget.diagnosis.status != HealthDiagnosisStatus.recovered;
  }

  ({Color bg, Color fg, Color border, IconData icon}) _severityStyle(
    String severity,
  ) {
    return switch (severity.trim().toLowerCase()) {
      'high' || 'severe' || 'critical' => (
        bg: context.leafia.terracottaTint,
        fg: context.leafia.onTerracottaTint,
        border: context.leafia.terracottaClay,
        icon: Icons.warning_amber_rounded,
      ),
      'moderate' || 'medium' => (
        bg: context.leafia.surfaceSubtle,
        fg: context.leafia.onSurfaceCard,
        border: context.leafia.sunAmber,
        icon: Icons.info_outline_rounded,
      ),
      _ => (
        bg: context.leafia.sageTint,
        fg: context.leafia.onSageTint,
        border: context.leafia.sageBorder,
        icon: Icons.eco_outlined,
      ),
    };
  }

  String _formatLabel(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[_-]+'), ' ');
    if (cleaned.isEmpty) return 'General';
    return cleaned
        .split(RegExp(r'\s+'))
        .map(
          (word) => word.isEmpty
              ? ''
              : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  String _formatDate(DateTime date) {
    return '${formatShortMonthDay(date)}, ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final diagnosis = widget.diagnosis;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final severityStyle = _severityStyle(diagnosis.severity);
    final causeLabel = _formatLabel(diagnosis.causeCategory);
    final severityLabel = _formatLabel(diagnosis.severity);
    final symptomText = diagnosis.symptomSummary.trim();
    final treatmentText = diagnosis.treatmentPlan.trim();
    final hasPhoto =
        diagnosis.photoPath != null && diagnosis.photoPath!.trim().isNotEmpty;
    final diagnosedDate = _formatDate(diagnosis.diagnosedAt);
    final resolvedDate = diagnosis.resolvedAt != null
        ? _formatDate(diagnosis.resolvedAt!)
        : null;

    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(
          color: diagnosis.status == HealthDiagnosisStatus.active
              ? context.leafia.terracottaClay.withValues(alpha: 0.35)
              : context.leafia.outlineSubtle,
        ),
        boxShadow: context.leafia.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: optional photo, diagnosis title, date, delete button
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasPhoto) ...[
                ClipRRect(
                  borderRadius: LeafiaRadii.borderBase,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: PlantPhotoBox(
                      photoPath: diagnosis.photoPath,
                      cacheWidth: 160,
                      fallbackIconSize: 22,
                    ),
                  ),
                ),
                const SizedBox(width: LeafiaSpacing.gutterMd),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      diagnosis.diagnosisTitle,
                      style: LeafiaTypography.titleMd,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      resolvedDate != null &&
                              diagnosis.status ==
                                  HealthDiagnosisStatus.recovered
                          ? 'Diagnosed $diagnosedDate • Recovered $resolvedDate'
                          : 'Diagnosed $diagnosedDate',
                      style: LeafiaTypography.tabular(LeafiaTypography.bodySm),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey('health-delete-${diagnosis.id}'),
                tooltip: 'Delete ${diagnosis.diagnosisTitle}',
                onPressed: widget.onDelete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: context.leafia.terracottaDeep,
                ),
              ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),

          // Cause category & severity badges
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterXs,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.gutterSm,
                  vertical: LeafiaSpacing.gutterXs,
                ),
                decoration: BoxDecoration(
                  color: context.leafia.surfaceSubtle,
                  borderRadius: LeafiaRadii.borderFull,
                  border: Border.all(color: context.leafia.outlineSubtle),
                ),
                child: Text(
                  causeLabel,
                  style: LeafiaTypography.labelSm.copyWith(
                    color: context.leafia.onSurfaceSubtle,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.gutterSm,
                  vertical: LeafiaSpacing.gutterXs,
                ),
                decoration: BoxDecoration(
                  color: severityStyle.bg,
                  borderRadius: LeafiaRadii.borderFull,
                  border: Border.all(
                    color: severityStyle.border.withValues(alpha: 0.55),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(severityStyle.icon, size: 14, color: severityStyle.fg),
                    const SizedBox(width: LeafiaSpacing.gutterXs),
                    Text(
                      '$severityLabel Severity',
                      style: LeafiaTypography.labelSm.copyWith(
                        color: severityStyle.fg,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (symptomText.isNotEmpty) ...[
            const SizedBox(height: LeafiaSpacing.gutterMd),
            Text(
              symptomText,
              style: LeafiaTypography.bodyMd.copyWith(
                color: context.leafia.onSurfaceSubtle,
              ),
            ),
          ],

          // Expandable / readable treatment plan
          if (treatmentText.isNotEmpty) ...[
            const SizedBox(height: LeafiaSpacing.gutterSm),
            Container(
              decoration: BoxDecoration(
                color: context.leafia.surfaceSubtle,
                borderRadius: LeafiaRadii.borderMd,
                border: Border.all(color: context.leafia.outlineSubtle),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    button: true,
                    expanded: _treatmentExpanded,
                    label: _treatmentExpanded
                        ? 'Collapse treatment plan'
                        : 'Expand treatment plan',
                    child: InkWell(
                      key: ValueKey('health-treatment-toggle-${diagnosis.id}'),
                      onTap: () => setState(
                        () => _treatmentExpanded = !_treatmentExpanded,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: LeafiaSpacing.gutterMd,
                            vertical: LeafiaSpacing.gutterSm,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.checklist_rounded,
                                size: 18,
                                color: context.leafia.forestGreen,
                              ),
                              const SizedBox(width: LeafiaSpacing.gutterSm),
                              const Expanded(
                                child: Text(
                                  'Treatment Plan',
                                  style: LeafiaTypography.labelLg,
                                ),
                              ),
                              AnimatedRotation(
                                turns: _treatmentExpanded ? 0.5 : 0.0,
                                duration: disableAnimations
                                    ? Duration.zero
                                    : LeafiaMotion.accordionToggleDuration,
                                curve: LeafiaMotion.accordionToggleCurve,
                                child: Icon(
                                  Icons.expand_more_rounded,
                                  size: 20,
                                  color: context.leafia.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: disableAnimations
                        ? Duration.zero
                        : LeafiaMotion.accordionToggleDuration,
                    curve: LeafiaMotion.accordionToggleCurve,
                    alignment: Alignment.topCenter,
                    child: _treatmentExpanded
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(
                              LeafiaSpacing.gutterMd,
                              0,
                              LeafiaSpacing.gutterMd,
                              LeafiaSpacing.gutterMd,
                            ),
                            child: Text(
                              treatmentText,
                              style: LeafiaTypography.bodyMd,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: LeafiaSpacing.gutterMd),

          // Status selector (Active -> Monitoring -> Recovered)
          const Text('Recovery Status', style: LeafiaTypography.labelSm),
          const SizedBox(height: LeafiaSpacing.gutterXs),
          Row(
            children: [
              for (var i = 0; i < HealthDiagnosisStatus.values.length; i++) ...[
                Expanded(
                  child: _DiagnosisStatusChip(
                    key: ValueKey(
                      'health-status-${diagnosis.id}-${HealthDiagnosisStatus.values[i].name}',
                    ),
                    status: HealthDiagnosisStatus.values[i],
                    selected:
                        diagnosis.status == HealthDiagnosisStatus.values[i],
                    disableAnimations: disableAnimations,
                    onTap: () =>
                        widget.onSelectStatus(HealthDiagnosisStatus.values[i]),
                  ),
                ),
                if (i < HealthDiagnosisStatus.values.length - 1)
                  const SizedBox(width: LeafiaSpacing.gutterSm),
              ],
            ],
          ),

          const SizedBox(height: LeafiaSpacing.gutterMd),
          Divider(height: 1, color: context.leafia.outlineSubtle),
          const SizedBox(height: LeafiaSpacing.gutterSm),

          // 1-tap actions: Start Treatment Schedule & Quarantine Plant / Clear Quarantine
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterSm,
            children: [
              TactileButton(
                key: ValueKey('health-start-treatment-${diagnosis.id}'),
                label: 'Start Treatment Schedule',
                icon: Icons.event_available_rounded,
                compact: true,
                backgroundColor: context.leafia.forestGreen,
                foregroundColor: context.leafia.onForestGreen,
                lipColor: context.leafia.forestGreenLip,
                onPressed: widget.onStartTreatmentSchedule,
              ),
              TactileButton(
                key: ValueKey('health-quarantine-${diagnosis.id}'),
                label: widget.isPlantQuarantined
                    ? 'Clear Quarantine'
                    : 'Quarantine Plant',
                icon: widget.isPlantQuarantined
                    ? Icons.verified_user_outlined
                    : Icons.shield_outlined,
                compact: true,
                backgroundColor: widget.isPlantQuarantined
                    ? context.leafia.sageTint
                    : context.leafia.terracottaTint,
                foregroundColor: widget.isPlantQuarantined
                    ? context.leafia.onSageTint
                    : context.leafia.onTerracottaTint,
                borderColor: widget.isPlantQuarantined
                    ? context.leafia.sageBorder
                    : context.leafia.sunAmber,
                onPressed: widget.onToggleQuarantine,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DiagnosisStatusChip extends StatelessWidget {
  const _DiagnosisStatusChip({
    super.key,
    required this.status,
    required this.selected,
    required this.disableAnimations,
    required this.onTap,
  });

  final HealthDiagnosisStatus status;
  final bool selected;
  final bool disableAnimations;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (status) {
      HealthDiagnosisStatus.active =>
        selected
            ? (
                context.leafia.terracottaDeep,
                context.leafia.onTerracottaDeep,
                context.leafia.terracottaDeep,
              )
            : (
                context.leafia.surfaceSubtle,
                context.leafia.onSurfaceSubtle,
                context.leafia.outlineSubtle,
              ),
      HealthDiagnosisStatus.monitoring =>
        selected
            ? (
                context.leafia.sunAmber.withValues(alpha: 0.2),
                context.leafia.onSurfaceCard,
                context.leafia.sunAmber,
              )
            : (
                context.leafia.surfaceSubtle,
                context.leafia.onSurfaceSubtle,
                context.leafia.outlineSubtle,
              ),
      HealthDiagnosisStatus.recovered =>
        selected
            ? (
                context.leafia.forestGreen,
                context.leafia.onForestGreen,
                context.leafia.forestGreen,
              )
            : (
                context.leafia.surfaceSubtle,
                context.leafia.onSurfaceSubtle,
                context.leafia.outlineSubtle,
              ),
    };

    return Semantics(
      button: true,
      selected: selected,
      label: 'Set status to ${status.displayName}',
      child: InkWell(
        onTap: onTap,
        borderRadius: LeafiaRadii.borderFull,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            child: AnimatedContainer(
              duration: disableAnimations
                  ? Duration.zero
                  : LeafiaMotion.tapPressDuration,
              curve: LeafiaMotion.tapPressCurve,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: LeafiaSpacing.gutterSm,
                vertical: LeafiaSpacing.gutterSm,
              ),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: LeafiaRadii.borderFull,
                border: Border.all(color: border),
              ),
              child: Text(
                status.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: LeafiaTypography.labelSm.copyWith(
                  color: fg,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
