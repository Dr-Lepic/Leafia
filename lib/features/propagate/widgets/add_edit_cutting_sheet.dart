import 'dart:io';

import 'package:drift/drift.dart' as drift;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/core/widgets/unsaved_changes_dialog.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:material_ui/material_ui.dart';

/// Opens a modal bottom sheet to create a new propagation cutting or edit an
/// [existingCutting]. Returns the saved cutting ID, or `null` if cancelled or deleted.
Future<int?> showAddEditCuttingSheet(
  BuildContext context, {
  Propagation? existingCutting,
}) {
  return showModalBottomSheet<int?>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => AddEditCuttingSheet(existingCutting: existingCutting),
  );
}

class AddEditCuttingSheet extends ConsumerStatefulWidget {
  const AddEditCuttingSheet({super.key, this.existingCutting});

  final Propagation? existingCutting;

  @override
  ConsumerState<AddEditCuttingSheet> createState() =>
      _AddEditCuttingSheetState();
}

class _AddEditCuttingSheetState extends ConsumerState<AddEditCuttingSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _speciesController = TextEditingController();
  final _containerController = TextEditingController();
  final _notesController = TextEditingController();

  int? _parentPlantId;
  PropagationMedium _medium = PropagationMedium.water;
  PropagationStage _stage = PropagationStage.cutting;
  int _waterRefreshIntervalDays = 5;
  String? _photoPath;
  bool _isSaving = false;
  bool _allowPop = false;
  bool _isPromptingDiscard = false;
  bool _wasDirty = false;
  late String _initialDraftSignature;

  bool get _isEditing => widget.existingCutting != null;

  String _currentDraftSignature() {
    return [
      _nameController.text,
      _speciesController.text,
      _containerController.text,
      _notesController.text,
      '${_parentPlantId ?? ''}',
      _medium.name,
      _stage.name,
      '$_waterRefreshIntervalDays',
      _photoPath ?? '',
    ].join('\u001f');
  }

  bool get _hasUnsavedChanges =>
      _currentDraftSignature() != _initialDraftSignature;

  void _syncDirtyState() {
    final dirty = _hasUnsavedChanges;
    if (dirty != _wasDirty && mounted) {
      setState(() => _wasDirty = dirty);
    }
  }

  Future<void> _handleRequestClose() async {
    if (_isSaving || _isPromptingDiscard) return;
    if (!_hasUnsavedChanges) {
      Navigator.of(context).pop();
      return;
    }
    _isPromptingDiscard = true;
    try {
      final shouldDiscard = await confirmDiscardUnsavedChanges(context);
      if (shouldDiscard && mounted) {
        setState(() => _allowPop = true);
        Navigator.of(context).pop();
      }
    } finally {
      _isPromptingDiscard = false;
    }
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.existingCutting;
    if (existing != null) {
      _nameController.text = existing.name;
      _speciesController.text = existing.speciesName ?? '';
      _containerController.text = existing.containerNote ?? '';
      _notesController.text = existing.notes ?? '';
      _parentPlantId = existing.parentPlantId;
      _medium = existing.medium;
      _stage = existing.stage;
      _waterRefreshIntervalDays = existing.waterRefreshIntervalDays ?? 5;
      _photoPath = existing.photoPath;
    }
    _initialDraftSignature = _currentDraftSignature();
    _nameController.addListener(_syncDirtyState);
    _speciesController.addListener(_syncDirtyState);
    _containerController.addListener(_syncDirtyState);
    _notesController.addListener(_syncDirtyState);
  }

  @override
  void dispose() {
    _nameController.removeListener(_syncDirtyState);
    _speciesController.removeListener(_syncDirtyState);
    _containerController.removeListener(_syncDirtyState);
    _notesController.removeListener(_syncDirtyState);
    _nameController.dispose();
    _speciesController.dispose();
    _containerController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      final storedPath = await ref
          .read(photoStorageServiceProvider)
          .savePhoto(File(picked.path), prefix: 'cutting');
      if (!mounted) return;
      setState(() => _photoPath = storedPath);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not access photo picker on this device.'),
          ),
        );
    }
  }

  Future<void> _saveCutting() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    setState(() => _isSaving = true);
    try {
      final dao = ref.read(propagationsDaoProvider);
      final now = ref.read(todayClockProvider)();
      final today = AdaptiveWateringScheduler.dateOnly(now);

      final name = _nameController.text.trim();
      final speciesRaw = _speciesController.text.trim();
      final containerRaw = _containerController.text.trim();
      final notesRaw = _notesController.text.trim();

      final species = speciesRaw.isEmpty ? null : speciesRaw;
      final container = containerRaw.isEmpty ? null : containerRaw;
      final notes = notesRaw.isEmpty ? null : notesRaw;

      final isWater = _medium == PropagationMedium.water;
      final refreshInterval = isWater ? _waterRefreshIntervalDays : null;

      if (_isEditing) {
        final existing = widget.existingCutting!;
        DateTime? nextRefresh;
        if (isWater) {
          final intervalChanged =
              existing.medium != PropagationMedium.water ||
              existing.waterRefreshIntervalDays != _waterRefreshIntervalDays;
          nextRefresh = intervalChanged
              ? today.add(Duration(days: _waterRefreshIntervalDays))
              : existing.nextWaterRefreshAt;
        }

        await dao.updatePropagationFields(
          existing.id,
          PropagationsCompanion(
            parentPlantId: drift.Value(_parentPlantId),
            name: drift.Value(name),
            speciesName: drift.Value(species),
            medium: drift.Value(_medium),
            containerNote: drift.Value(container),
            stage: drift.Value(_stage),
            waterRefreshIntervalDays: drift.Value(refreshInterval),
            nextWaterRefreshAt: drift.Value(nextRefresh),
            photoPath: drift.Value(_photoPath),
            notes: drift.Value(notes),
          ),
        );
        if (mounted) {
          _allowPop = true;
          Navigator.of(context).pop(existing.id);
        }
      } else {
        final nextRefresh = isWater
            ? today.add(Duration(days: _waterRefreshIntervalDays))
            : null;
        final newId = await dao.createPropagation(
          PropagationsCompanion.insert(
            parentPlantId: drift.Value(_parentPlantId),
            name: name,
            speciesName: drift.Value(species),
            medium: _medium,
            containerNote: drift.Value(container),
            stage: drift.Value(_stage),
            startedAt: drift.Value(now),
            waterRefreshIntervalDays: drift.Value(refreshInterval),
            nextWaterRefreshAt: drift.Value(nextRefresh),
            photoPath: drift.Value(_photoPath),
            notes: drift.Value(notes),
          ),
        );
        if (mounted) {
          _allowPop = true;
          Navigator.of(context).pop(newId);
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _confirmAndDelete() async {
    final existing = widget.existingCutting;
    if (existing == null || _isSaving) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.leafia.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: LeafiaRadii.borderXl),
        title: const Text(
          'Delete Cutting?',
          style: LeafiaTypography.headlineMd,
        ),
        content: Text(
          'Remove "${existing.name}" from your Propagation Station? This cannot be undone.',
          style: LeafiaTypography.bodyMd,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Cancel',
              style: LeafiaTypography.labelLg.copyWith(
                color: context.leafia.onSurfaceSubtle,
              ),
            ),
          ),
          TextButton(
            key: const ValueKey('confirm-delete-cutting-button'),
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

    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);
    try {
      HapticFeedback.mediumImpact();
      await ref.read(propagationsDaoProvider).deletePropagation(existing.id);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      _allowPop = true;
      Navigator.of(context).pop(null);
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Deleted ${existing.name}')),
        );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final plants = ref.watch(plantsStreamProvider).asData?.value ?? const [];
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final selectableStages = <PropagationStage>[
      PropagationStage.cutting,
      PropagationStage.rooting,
      PropagationStage.rooted,
      if (_isEditing && widget.existingCutting!.stage == PropagationStage.potted)
        PropagationStage.potted,
    ];

    final canPop = _allowPop || _isSaving || !_hasUnsavedChanges;

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleRequestClose();
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: ClipRRect(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(LeafiaRadii.xl),
            ),
            child: Scaffold(
              backgroundColor: context.leafia.canvas,
              body: SafeArea(
                top: false,
                child: Column(
                  children: [
                    const SizedBox(height: LeafiaSpacing.gutterSm),
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: context.leafia.outlineSubtle,
                          borderRadius: LeafiaRadii.borderFull,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        LeafiaSpacing.pageMargin,
                        LeafiaSpacing.gutterSm,
                        LeafiaSpacing.gutterSm,
                        LeafiaSpacing.gutterSm,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _isEditing ? 'Edit Cutting' : 'New Cutting',
                              style: LeafiaTypography.headlineMd,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            onPressed: _handleRequestClose,
                            icon: Icon(
                              Icons.close_rounded,
                              color: context.leafia.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: Form(
                      key: _formKey,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(
                          LeafiaSpacing.pageMargin,
                          LeafiaSpacing.gutterXs,
                          LeafiaSpacing.pageMargin,
                          LeafiaSpacing.section,
                        ),
                        children: [
                          _buildPhotoSection(),
                          const SizedBox(height: LeafiaSpacing.gutterLg),
                          _buildIdentitySection(),
                          if (plants.isNotEmpty) ...[
                            const SizedBox(height: LeafiaSpacing.gutterLg),
                            _buildParentPlantSection(plants),
                          ],
                          const SizedBox(height: LeafiaSpacing.gutterLg),
                          _buildMediumSection(),
                          const SizedBox(height: LeafiaSpacing.gutterLg),
                          _buildStageSection(selectableStages),
                          const SizedBox(height: LeafiaSpacing.gutterLg),
                          _buildNotesSection(),
                          if (_isEditing) ...[
                            const SizedBox(height: LeafiaSpacing.gutterLg),
                            _buildDeleteSection(),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(
                      LeafiaSpacing.pageMargin,
                      LeafiaSpacing.gutterMd,
                      LeafiaSpacing.pageMargin,
                      LeafiaSpacing.gutterLg,
                    ),
                    decoration: BoxDecoration(
                      color: context.leafia.surfaceCard,
                      border: Border(
                        top: BorderSide(color: context.leafia.outlineSubtle),
                      ),
                    ),
                    child: TactileButton(
                      key: const ValueKey('save-cutting-button'),
                      label: _isEditing ? 'Save Changes' : 'Save Cutting',
                      icon: Icons.check_rounded,
                      backgroundColor: context.leafia.forestGreen,
                      foregroundColor: context.leafia.onForestGreen,
                      lipColor: context.leafia.forestGreenLip,
                      expand: true,
                      onPressed: _isSaving ? null : _saveCutting,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildPhotoSection() {
    return _CuttingFormCard(
      title: 'Cutting Photo (Optional)',
      child: Row(
        children: [
          ClipRRect(
            borderRadius: LeafiaRadii.borderMd,
            child: SizedBox(
              width: 72,
              height: 72,
              child: PlantPhotoBox(
                photoPath: _photoPath,
                cacheWidth: 192,
                fallbackColor: context.leafia.sageTint,
                fallbackIconColor: context.leafia.forestGreen,
                fallbackIconSize: 30,
              ),
            ),
          ),
          const SizedBox(width: LeafiaSpacing.gutterMd),
          Expanded(
            child: Wrap(
              spacing: LeafiaSpacing.gutterSm,
              runSpacing: LeafiaSpacing.gutterSm,
              children: [
                TactileButton.subtle(
                  label: 'Gallery',
                  icon: Icons.photo_library_outlined,
                  compact: true,
                  onPressed: () => _pickPhoto(ImageSource.gallery),
                ),
                TactileButton.subtle(
                  label: 'Camera',
                  icon: Icons.photo_camera_outlined,
                  compact: true,
                  onPressed: () => _pickPhoto(ImageSource.camera),
                ),
                if (_photoPath != null)
                  TactileButton.subtle(
                    label: 'Remove',
                    icon: Icons.delete_outline_rounded,
                    compact: true,
                    onPressed: () => setState(() => _photoPath = null),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIdentitySection() {
    return _CuttingFormCard(
      title: 'Cutting Details',
      child: Column(
        children: [
          TextFormField(
            key: const ValueKey('cutting-name-field'),
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Cutting Name',
              hintText: 'e.g. Golden Pothos Cutting',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter a cutting name';
              }
              return null;
            },
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          TextFormField(
            key: const ValueKey('cutting-species-field'),
            controller: _speciesController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Species Name (optional)',
              hintText: 'e.g. Epipremnum aureum',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParentPlantSection(List<Plant> plants) {
    return _CuttingFormCard(
      title: 'Parent Plant (Optional)',
      subtitle: 'Link this cutting to a mother plant in My Plants.',
      child: Wrap(
        spacing: LeafiaSpacing.gutterSm,
        runSpacing: LeafiaSpacing.gutterSm,
        children: [
          ChoiceChip(
            label: const Text('None'),
            selected: _parentPlantId == null,
            selectedColor: context.leafia.sageTint,
            backgroundColor: context.leafia.surfaceSubtle,
            side: BorderSide(
              color: _parentPlantId == null
                  ? context.leafia.forestGreen
                  : context.leafia.outlineSubtle,
            ),
            labelStyle: LeafiaTypography.labelSm.copyWith(
              color: _parentPlantId == null
                  ? context.leafia.onSageTint
                  : context.leafia.onSurfaceSubtle,
            ),
            onSelected: (_) => setState(() => _parentPlantId = null),
          ),
          for (final plant in plants)
            ChoiceChip(
              label: Text(plant.nickname),
              selected: _parentPlantId == plant.id,
              selectedColor: context.leafia.sageTint,
              backgroundColor: context.leafia.surfaceSubtle,
              side: BorderSide(
                color: _parentPlantId == plant.id
                    ? context.leafia.forestGreen
                    : context.leafia.outlineSubtle,
              ),
              labelStyle: LeafiaTypography.labelSm.copyWith(
                color: _parentPlantId == plant.id
                    ? context.leafia.onSageTint
                    : context.leafia.onSurfaceSubtle,
              ),
              onSelected: (_) {
                setState(() {
                  _parentPlantId = plant.id;
                  if (_speciesController.text.trim().isEmpty) {
                    _speciesController.text = plant.speciesName;
                  }
                });
              },
            ),
        ],
      ),
    );
  }

  Widget _buildMediumSection() {
    return _CuttingFormCard(
      title: 'Medium & Container',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterSm,
            children: [
              for (final medium in PropagationMedium.values)
                ChoiceChip(
                  key: ValueKey('cutting-medium-${medium.name}'),
                  label: Text(medium.displayName),
                  selected: _medium == medium,
                  selectedColor: medium == PropagationMedium.water
                      ? context.leafia.waterTint
                      : context.leafia.sageTint,
                  backgroundColor: context.leafia.surfaceSubtle,
                  side: BorderSide(
                    color: _medium == medium
                        ? (medium == PropagationMedium.water
                              ? context.leafia.waterBlueDeep
                              : context.leafia.forestGreen)
                        : context.leafia.outlineSubtle,
                  ),
                  labelStyle: LeafiaTypography.labelSm.copyWith(
                    color: _medium == medium
                        ? (medium == PropagationMedium.water
                              ? context.leafia.onWaterTint
                              : context.leafia.onSageTint)
                        : context.leafia.onSurfaceSubtle,
                  ),
                  onSelected: (_) => setState(() => _medium = medium),
                ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          TextFormField(
            key: const ValueKey('cutting-container-field'),
            controller: _containerController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Container Note (optional)',
              hintText: 'e.g. Glass Tube, Prop Box, Mini Jar',
            ),
          ),
          if (_medium == PropagationMedium.water) ...[
            const SizedBox(height: LeafiaSpacing.gutterMd),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: LeafiaSpacing.gutterMd,
                vertical: LeafiaSpacing.gutterXs,
              ),
              decoration: BoxDecoration(
                color: context.leafia.waterTint,
                borderRadius: LeafiaRadii.borderMd,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.water_drop_rounded,
                    size: 18,
                    color: context.leafia.waterBlueDeep,
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  Expanded(
                    child: Text(
                      'Refresh every $_waterRefreshIntervalDays ${_waterRefreshIntervalDays == 1 ? 'day' : 'days'}',
                      key: const ValueKey('water-refresh-interval-label'),
                      style: LeafiaTypography.tabular(
                        LeafiaTypography.labelLg,
                      ).copyWith(color: context.leafia.onWaterTint),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Decrease refresh interval',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: _waterRefreshIntervalDays > 1
                        ? () => setState(() => _waterRefreshIntervalDays -= 1)
                        : null,
                    icon: Icon(
                      Icons.remove_circle_outline_rounded,
                      color: context.leafia.waterBlueDeep,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Increase refresh interval',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: _waterRefreshIntervalDays < 30
                        ? () => setState(() => _waterRefreshIntervalDays += 1)
                        : null,
                    icon: Icon(
                      Icons.add_circle_outline_rounded,
                      color: context.leafia.waterBlueDeep,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStageSection(List<PropagationStage> stages) {
    return _CuttingFormCard(
      title: 'Rooting Stage',
      child: Wrap(
        spacing: LeafiaSpacing.gutterSm,
        runSpacing: LeafiaSpacing.gutterSm,
        children: [
          for (final stage in stages)
            ChoiceChip(
              key: ValueKey('cutting-stage-chip-${stage.name}'),
              label: Text(stage.displayName),
              selected: _stage == stage,
              selectedColor: context.leafia.sageTint,
              backgroundColor: context.leafia.surfaceSubtle,
              side: BorderSide(
                color: _stage == stage
                    ? context.leafia.forestGreen
                    : context.leafia.outlineSubtle,
              ),
              labelStyle: LeafiaTypography.labelSm.copyWith(
                color: _stage == stage
                    ? context.leafia.onSageTint
                    : context.leafia.onSurfaceSubtle,
              ),
              onSelected: (_) => setState(() => _stage = stage),
            ),
        ],
      ),
    );
  }

  Widget _buildNotesSection() {
    return _CuttingFormCard(
      title: 'Root Notes',
      child: TextFormField(
        key: const ValueKey('cutting-notes-field'),
        controller: _notesController,
        maxLines: 3,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Notes (optional)',
          hintText: 'Node status, root length, rooting hormone used...',
        ),
      ),
    );
  }

  Widget _buildDeleteSection() {
    return TactileButton(
      key: const ValueKey('delete-cutting-button'),
      label: 'Delete Cutting',
      icon: Icons.delete_outline_rounded,
      backgroundColor: context.leafia.terracottaTint,
      foregroundColor: context.leafia.onTerracottaTint,
      borderColor: context.leafia.terracottaDeep,
      expand: true,
      onPressed: _isSaving ? null : _confirmAndDelete,
    );
  }
}

class _CuttingFormCard extends StatelessWidget {
  const _CuttingFormCard({
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        boxShadow: context.leafia.cardShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: LeafiaRadii.borderXl,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: LeafiaTypography.titleMd),
              if (subtitle != null) ...[
                const SizedBox(height: LeafiaSpacing.gutterXs),
                Text(subtitle!, style: LeafiaTypography.bodySm),
              ],
              const SizedBox(height: LeafiaSpacing.gutterMd),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
