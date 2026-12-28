import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Modal bottom sheet to add, edit, or delete a [CareSchedule] for a plant.
class CareCycleEditorSheet extends ConsumerStatefulWidget {
  const CareCycleEditorSheet({
    super.key,
    required this.plantId,
    this.existingSchedule,
  });

  final int plantId;
  final CareSchedule? existingSchedule;

  @override
  ConsumerState<CareCycleEditorSheet> createState() =>
      _CareCycleEditorSheetState();
}

class _CareCycleEditorSheetState extends ConsumerState<CareCycleEditorSheet> {
  static const List<int> _presetIntervals = [3, 5, 7, 14, 21, 30];

  late CareTaskType _taskType;
  late int _intervalDays;
  late bool _adaptiveEnabled;
  int? _fertilizerId;
  late bool _isActive;
  late final TextEditingController _noteController;
  bool _saving = false;

  bool get _isEditing => widget.existingSchedule != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingSchedule;
    _taskType = existing?.taskType ?? CareTaskType.rotate;
    _intervalDays = existing?.intervalDays ?? _defaultIntervalFor(_taskType);
    _adaptiveEnabled =
        existing?.adaptiveEnabled ?? (_taskType == CareTaskType.water);
    _fertilizerId = existing?.fertilizerId;
    _isActive = existing?.isActive ?? true;
    _noteController = TextEditingController(text: existing?.customNote ?? '');
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  int _defaultIntervalFor(CareTaskType type) {
    return switch (type) {
      CareTaskType.water => 5,
      CareTaskType.fertilize => 21,
      CareTaskType.rotate => 14,
      CareTaskType.mist => 3,
      CareTaskType.wipeLeaves => 14,
      CareTaskType.repot => 90,
      CareTaskType.treatment => 7,
    };
  }

  IconData _iconForTaskType(CareTaskType type) {
    return switch (type) {
      CareTaskType.water => Icons.water_drop_rounded,
      CareTaskType.fertilize => Icons.science_rounded,
      CareTaskType.rotate => Icons.rotate_right_rounded,
      CareTaskType.mist => Icons.grain_rounded,
      CareTaskType.wipeLeaves => Icons.cleaning_services_rounded,
      CareTaskType.repot => Icons.yard_rounded,
      CareTaskType.treatment => Icons.healing_rounded,
    };
  }

  void _selectTaskType(CareTaskType type) {
    setState(() {
      _taskType = type;
      if (!_isEditing) {
        _intervalDays = _defaultIntervalFor(type);
        _adaptiveEnabled = type == CareTaskType.water;
      } else if (type != CareTaskType.water) {
        _adaptiveEnabled = false;
      }
      if (type != CareTaskType.fertilize) {
        _fertilizerId = null;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      final careDao = ref.read(careDaoProvider);
      final now = ref.read(todayClockProvider)();
      final today = AdaptiveWateringScheduler.dateOnly(now);
      final trimmedNote = _noteController.text.trim();
      final noteValue = trimmedNote.isEmpty ? null : trimmedNote;
      final effectiveAdaptive =
          _taskType == CareTaskType.water && _adaptiveEnabled;
      final effectiveFertilizer =
          _taskType == CareTaskType.fertilize ? _fertilizerId : null;

      final existing = widget.existingSchedule;
      if (existing == null) {
        await careDao.createSchedule(
          CareSchedulesCompanion.insert(
            plantId: widget.plantId,
            taskType: _taskType,
            intervalDays: _intervalDays,
            adaptiveEnabled: Value(effectiveAdaptive),
            nextDueAt: today.add(Duration(days: _intervalDays)),
            fertilizerId: Value(effectiveFertilizer),
            customNote: Value(noteValue),
            isActive: Value(_isActive),
          ),
        );
      } else {
        await careDao.updateSchedule(
          CareSchedulesCompanion(
            id: Value(existing.id),
            plantId: Value(existing.plantId),
            taskType: Value(_taskType),
            intervalDays: Value(_intervalDays),
            adaptiveEnabled: Value(effectiveAdaptive),
            nextDueAt: Value(existing.nextDueAt),
            lastCompletedAt: Value(existing.lastCompletedAt),
            snoozeCountCurrentCycle: Value(existing.snoozeCountCurrentCycle),
            consecutiveSnoozeCycles: Value(existing.consecutiveSnoozeCycles),
            fertilizerId: Value(effectiveFertilizer),
            customNote: Value(noteValue),
            isActive: Value(_isActive),
          ),
        );
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _delete() async {
    final existing = widget.existingSchedule;
    if (existing == null || _saving) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.leafia.surfaceCard,
        title: const Text(
          'Delete Care Cycle?',
          style: LeafiaTypography.headlineMd,
        ),
        content: Text(
          'Remove the ${existing.taskType.displayName} schedule for this plant? Past care logs will be kept.',
          style: LeafiaTypography.bodyMd,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: context.leafia.terracottaDeep,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    try {
      await ref.read(careDaoProvider).deleteSchedule(existing.id);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fertilizers =
        ref.watch(fertilizersStreamProvider).asData?.value ?? const [];
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            LeafiaSpacing.gutterXl,
            LeafiaSpacing.gutterMd,
            LeafiaSpacing.gutterXl,
            LeafiaSpacing.gutterXl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.leafia.outlineSubtle,
                    borderRadius: LeafiaRadii.borderFull,
                  ),
                ),
              ),
              const SizedBox(height: LeafiaSpacing.gutterLg),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing ? 'Edit Care Cycle' : 'Add Care Cycle',
                      style: LeafiaTypography.headlineMd,
                    ),
                  ),
                  if (_isEditing)
                    TextButton.icon(
                      onPressed: _saving ? null : _delete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: context.leafia.terracottaDeep,
                      ),
                      label: Text(
                        'Delete',
                        style: LeafiaTypography.labelLg.copyWith(
                          color: context.leafia.terracottaDeep,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: LeafiaSpacing.gutterMd),
              const Text('Care Task', style: LeafiaTypography.labelLg),
              const SizedBox(height: LeafiaSpacing.gutterSm),
              Wrap(
                spacing: LeafiaSpacing.gutterSm,
                runSpacing: LeafiaSpacing.gutterSm,
                children: CareTaskType.values.map((type) {
                  final selected = type == _taskType;
                  return ChoiceChip(
                    selected: selected,
                    onSelected: (_) => _selectTaskType(type),
                    avatar: Icon(
                      _iconForTaskType(type),
                      size: 16,
                      color: selected
                          ? context.leafia.onForestGreen
                          : context.leafia.onSurfaceSubtle,
                    ),
                    label: Text(
                      type.displayName,
                      style: LeafiaTypography.labelSm.copyWith(
                        color: selected
                            ? context.leafia.onForestGreen
                            : context.leafia.onSurfaceCard,
                      ),
                    ),
                    selectedColor: context.leafia.forestGreen,
                    backgroundColor: context.leafia.surfaceCard,
                    side: BorderSide(
                      color: selected
                          ? context.leafia.forestGreen
                          : context.leafia.outlineSubtle,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: LeafiaRadii.borderFull,
                    ),
                    showCheckmark: false,
                  );
                }).toList(),
              ),
              const SizedBox(height: LeafiaSpacing.gutterLg),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Cadence Interval',
                      style: LeafiaTypography.labelLg,
                    ),
                  ),
                  Text(
                    'Every $_intervalDays ${_intervalDays == 1 ? 'day' : 'days'}',
                    style: LeafiaTypography.tabular(
                      LeafiaTypography.titleMd,
                    ).copyWith(color: context.leafia.forestGreen),
                  ),
                ],
              ),
              const SizedBox(height: LeafiaSpacing.gutterSm),
              Row(
                children: [
                  _IntervalStepButton(
                    icon: Icons.remove_rounded,
                    tooltip: 'Decrease interval',
                    onTap: _intervalDays > AdaptiveWateringScheduler.minIntervalDays
                        ? () => setState(() => _intervalDays--)
                        : null,
                  ),
                  Expanded(
                    child: Slider(
                      value: _intervalDays.toDouble(),
                      min: AdaptiveWateringScheduler.minIntervalDays.toDouble(),
                      max: AdaptiveWateringScheduler.maxIntervalDays.toDouble(),
                      divisions: AdaptiveWateringScheduler.maxIntervalDays -
                          AdaptiveWateringScheduler.minIntervalDays,
                      activeColor: context.leafia.forestGreen,
                      inactiveColor: context.leafia.outlineSubtle,
                      onChanged: (v) =>
                          setState(() => _intervalDays = v.round()),
                    ),
                  ),
                  _IntervalStepButton(
                    icon: Icons.add_rounded,
                    tooltip: 'Increase interval',
                    onTap: _intervalDays < AdaptiveWateringScheduler.maxIntervalDays
                        ? () => setState(() => _intervalDays++)
                        : null,
                  ),
                ],
              ),
              Wrap(
                spacing: LeafiaSpacing.gutterSm,
                runSpacing: LeafiaSpacing.gutterXs,
                children: _presetIntervals.map((days) {
                  final selected = _intervalDays == days;
                  return ChoiceChip(
                    selected: selected,
                    onSelected: (_) => setState(() => _intervalDays = days),
                    label: Text(
                      '${days}d',
                      style: LeafiaTypography.tabular(
                        LeafiaTypography.labelSm,
                      ).copyWith(
                        color: selected
                            ? context.leafia.onSageTint
                            : context.leafia.textMuted,
                      ),
                    ),
                    selectedColor: context.leafia.sageTint,
                    backgroundColor: context.leafia.surfaceCard,
                    side: BorderSide(
                      color: selected
                          ? context.leafia.sageBorder
                          : context.leafia.outlineSubtle,
                    ),
                    showCheckmark: false,
                  );
                }).toList(),
              ),
              if (_taskType == CareTaskType.water) ...[
                const SizedBox(height: LeafiaSpacing.gutterMd),
                Material(
                  color: context.leafia.surfaceCard,
                  shape: RoundedRectangleBorder(
                    borderRadius: LeafiaRadii.borderMd,
                    side: BorderSide(color: context.leafia.outlineSubtle),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SwitchListTile(
                    value: _adaptiveEnabled,
                    onChanged: (v) => setState(() => _adaptiveEnabled = v),
                    activeTrackColor: context.leafia.waterBlueDeep,
                    title: const Text(
                      'Adaptive Scheduling',
                      style: LeafiaTypography.labelLg,
                    ),
                    subtitle: const Text(
                      'Suggests extending interval when marked Still Damp repeatedly',
                      style: LeafiaTypography.bodySm,
                    ),
                  ),
                ),
              ],
              if (_taskType == CareTaskType.fertilize &&
                  fertilizers.isNotEmpty) ...[
                const SizedBox(height: LeafiaSpacing.gutterMd),
                const Text('Fertilizer', style: LeafiaTypography.labelLg),
                const SizedBox(height: LeafiaSpacing.gutterSm),
                DropdownButtonFormField<int?>(
                  initialValue: fertilizers.any((f) => f.id == _fertilizerId)
                      ? _fertilizerId
                      : null,
                  decoration: const InputDecoration(
                    hintText: 'Select fertilizer (optional)',
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('None'),
                    ),
                    ...fertilizers.map(
                      (f) => DropdownMenuItem<int?>(
                        value: f.id,
                        child: Text(
                          f.npkRatio != null && f.npkRatio!.isNotEmpty
                              ? '${f.name} (${f.npkRatio})'
                              : f.name,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => _fertilizerId = value),
                ),
              ],
              const SizedBox(height: LeafiaSpacing.gutterMd),
              const Text('Custom Note', style: LeafiaTypography.labelLg),
              const SizedBox(height: LeafiaSpacing.gutterSm),
              TextField(
                controller: _noteController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'e.g., Quarter turn clockwise or dilute 2ml/L',
                ),
              ),
              const SizedBox(height: LeafiaSpacing.gutterMd),
              Material(
                color: context.leafia.surfaceCard,
                shape: RoundedRectangleBorder(
                  borderRadius: LeafiaRadii.borderMd,
                  side: BorderSide(color: context.leafia.outlineSubtle),
                ),
                clipBehavior: Clip.antiAlias,
                child: SwitchListTile(
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v),
                  activeTrackColor: context.leafia.forestGreen,
                  title: const Text(
                    'Active Schedule',
                    style: LeafiaTypography.labelLg,
                  ),
                  subtitle: const Text(
                    'Include this cycle in Today reminders',
                    style: LeafiaTypography.bodySm,
                  ),
                ),
              ),
              const SizedBox(height: LeafiaSpacing.gutterLg),
              TactileButton(
                label: _isEditing ? 'Save Changes' : 'Save Care Cycle',
                icon: Icons.check_rounded,
                backgroundColor: context.leafia.forestGreen,
                foregroundColor: context.leafia.onForestGreen,
                lipColor: context.leafia.forestGreenLip,
                expand: true,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntervalStepButton extends StatelessWidget {
  const _IntervalStepButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: context.leafia.surfaceCard,
                shape: BoxShape.circle,
                border: Border.all(color: context.leafia.outlineSubtle),
              ),
              child: Icon(
                icon,
                size: 18,
                color: onTap != null
                    ? context.leafia.forestGreen
                    : context.leafia.outlineSubtle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
