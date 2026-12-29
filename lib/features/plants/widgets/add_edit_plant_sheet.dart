import 'dart:io';

import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/photo_storage_service.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/core/widgets/unsaved_changes_dialog.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/daos/recipes_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/plant_encyclopedia.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the multi-section modal bottom sheet to create a new plant or edit
/// an [existingPlant]. Optional `initial*` fields prefill a new plant form
/// (e.g., when graduating a rooted propagation cutting, adopting from Wishlist,
/// or adding from the Plant Encyclopedia) when [existingPlant] is `null`.
/// Returns the created/updated plant ID, or `null` if cancelled.
Future<int?> showAddEditPlantSheet(
  BuildContext context, {
  Plant? existingPlant,
  String? initialNickname,
  String? initialSpeciesName,
  String? initialCoverPhotoPath,
  String? initialNotes,
  int? initialSpaceId,
  PlantEncyclopediaEntry? initialEncyclopediaEntry,
}) {
  return showModalBottomSheet<int?>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => AddEditPlantSheet(
      existingPlant: existingPlant,
      initialNickname: initialNickname,
      initialSpeciesName: initialSpeciesName,
      initialCoverPhotoPath: initialCoverPhotoPath,
      initialNotes: initialNotes,
      initialSpaceId: initialSpaceId,
      initialEncyclopediaEntry: initialEncyclopediaEntry,
    ),
  );
}

class AddEditPlantSheet extends ConsumerStatefulWidget {
  const AddEditPlantSheet({
    super.key,
    this.existingPlant,
    this.initialNickname,
    this.initialSpeciesName,
    this.initialCoverPhotoPath,
    this.initialNotes,
    this.initialSpaceId,
    this.initialEncyclopediaEntry,
  });

  final Plant? existingPlant;
  final String? initialNickname;
  final String? initialSpeciesName;
  final String? initialCoverPhotoPath;
  final String? initialNotes;
  final int? initialSpaceId;
  final PlantEncyclopediaEntry? initialEncyclopediaEntry;

  @override
  ConsumerState<AddEditPlantSheet> createState() => _AddEditPlantSheetState();
}

class _AddEditPlantSheetState extends ConsumerState<AddEditPlantSheet> {
  final _formKey = GlobalKey<FormState>();
  final _starterSearchController = TextEditingController();
  final _nicknameController = TextEditingController();
  final _speciesController = TextEditingController();
  final _potSizeController = TextEditingController();
  final _notesController = TextEditingController();

  // Inline create-space fallback controllers when no spaces exist yet.
  final _newSpaceNameController = TextEditingController();
  final _newSpaceAirflowController = TextEditingController();
  LightLevel _newSpaceLight = LightLevel.brightIndirect;
  bool _showInlineSpaceCreator = false;

  String _starterQuery = '';
  PlantEncyclopediaEntry? _selectedEntry;
  String? _lastAutoFilledNickname;

  String? _coverPhotoPath;
  int? _selectedSpaceId;
  int? _selectedSoilMixId;
  PotMaterial _potMaterial = PotMaterial.terracotta;
  bool _hasDrainage = true;
  WateringMethod _wateringMethod = WateringMethod.topWater;
  int _wateringIntervalDays = 7;
  bool _mistingSensitive = false;
  bool? _petSafe;
  PlantStatus _status = PlantStatus.thriving;
  bool _isSaving = false;
  bool _allowPop = false;
  bool _isPromptingDiscard = false;
  bool _wasDirty = false;
  late String _initialDraftSignature;

  bool get _isEditing => widget.existingPlant != null;

  String _currentDraftSignature() {
    return [
      _nicknameController.text,
      _speciesController.text,
      _potSizeController.text,
      _notesController.text,
      _newSpaceNameController.text,
      _newSpaceAirflowController.text,
      _coverPhotoPath ?? '',
      '${_selectedSpaceId ?? ''}',
      '${_selectedSoilMixId ?? ''}',
      _potMaterial.name,
      '$_hasDrainage',
      _wateringMethod.name,
      '$_wateringIntervalDays',
      '$_mistingSensitive',
      '${_petSafe ?? ''}',
      _status.name,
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
    final existing = widget.existingPlant;
    if (existing != null) {
      _nicknameController.text = existing.nickname;
      _speciesController.text = existing.speciesName;
      _coverPhotoPath = existing.coverPhotoPath;
      _selectedSpaceId = existing.spaceId;
      _selectedSoilMixId = existing.soilMixId;
      _potMaterial = existing.potMaterial;
      if (existing.potSizeInches != null) {
        final size = existing.potSizeInches!;
        _potSizeController.text = size == size.roundToDouble()
            ? size.toInt().toString()
            : size.toStringAsFixed(1);
      }
      _hasDrainage = existing.hasDrainage;
      _wateringMethod = existing.wateringMethod;
      _mistingSensitive = existing.mistingSensitive;
      _petSafe = existing.petSafe;
      _status = existing.status;
      _notesController.text = existing.notes ?? '';
    } else {
      final preset = widget.initialEncyclopediaEntry;
      if (preset != null) {
        _selectedEntry = preset;
        _nicknameController.text = preset.commonName;
        _lastAutoFilledNickname = preset.commonName;
        _speciesController.text = preset.speciesName;
        _wateringIntervalDays = preset.defaultWateringDays;
        _potMaterial = preset.defaultPotMaterial;
        final size = preset.defaultPotSizeInches;
        _potSizeController.text = size == size.roundToDouble()
            ? size.toInt().toString()
            : size.toStringAsFixed(1);
        _wateringMethod = preset.defaultWateringMethod;
        _petSafe = preset.petSafe;
        _mistingSensitive = preset.mistingSensitive;
      } else {
        _potSizeController.text = '6';
      }
      if (widget.initialNickname != null &&
          widget.initialNickname!.trim().isNotEmpty) {
        _nicknameController.text = widget.initialNickname!;
      }
      if (widget.initialSpeciesName != null &&
          widget.initialSpeciesName!.trim().isNotEmpty) {
        _speciesController.text = widget.initialSpeciesName!;
      }
      if (widget.initialSpaceId != null) {
        _selectedSpaceId = widget.initialSpaceId;
      }
      final trimmedPhoto = widget.initialCoverPhotoPath?.trim();
      if (trimmedPhoto != null && trimmedPhoto.isNotEmpty) {
        _coverPhotoPath = trimmedPhoto;
      }
      if (widget.initialNotes != null && widget.initialNotes!.trim().isNotEmpty) {
        _notesController.text = widget.initialNotes!;
      }
    }
    _initialDraftSignature = _currentDraftSignature();
    _nicknameController.addListener(_syncDirtyState);
    _speciesController.addListener(_syncDirtyState);
    _potSizeController.addListener(_syncDirtyState);
    _notesController.addListener(_syncDirtyState);
    _newSpaceNameController.addListener(_syncDirtyState);
    _newSpaceAirflowController.addListener(_syncDirtyState);
  }

  @override
  void dispose() {
    _nicknameController.removeListener(_syncDirtyState);
    _speciesController.removeListener(_syncDirtyState);
    _potSizeController.removeListener(_syncDirtyState);
    _notesController.removeListener(_syncDirtyState);
    _newSpaceNameController.removeListener(_syncDirtyState);
    _newSpaceAirflowController.removeListener(_syncDirtyState);
    _starterSearchController.dispose();
    _nicknameController.dispose();
    _speciesController.dispose();
    _potSizeController.dispose();
    _notesController.dispose();
    _newSpaceNameController.dispose();
    _newSpaceAirflowController.dispose();
    super.dispose();
  }

  void _applyEncyclopediaEntry(PlantEncyclopediaEntry entry) {
    final currentNickname = _nicknameController.text.trim();
    final shouldFillNickname =
        currentNickname.isEmpty ||
        (_lastAutoFilledNickname != null &&
            currentNickname == _lastAutoFilledNickname);

    setState(() {
      _selectedEntry = entry;
      _speciesController.text = entry.speciesName;
      if (shouldFillNickname) {
        _nicknameController.text = entry.commonName;
        _lastAutoFilledNickname = entry.commonName;
      }
      _wateringIntervalDays = entry.defaultWateringDays;
      _potMaterial = entry.defaultPotMaterial;
      final size = entry.defaultPotSizeInches;
      _potSizeController.text = size == size.roundToDouble()
          ? size.toInt().toString()
          : size.toStringAsFixed(1);
      _wateringMethod = entry.defaultWateringMethod;
      _petSafe = entry.petSafe;
      _mistingSensitive = entry.mistingSensitive;
    });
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
          .savePhoto(File(picked.path), prefix: 'plant');
      if (!mounted) return;
      setState(() => _coverPhotoPath = storedPath);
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

  Future<void> _createInlineSpace(int currentCount) async {
    final name = _newSpaceNameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Please enter a name for the space.')),
        );
      return;
    }

    final newId = await ref.read(spacesDaoProvider).createSpace(
      SpacesCompanion.insert(
        name: name,
        lightLevel: _newSpaceLight,
        airflowNote: drift.Value(_newSpaceAirflowController.text.trim()),
        sortOrder: drift.Value(currentCount),
      ),
    );
    if (!mounted) return;
    setState(() {
      _selectedSpaceId = newId;
      _showInlineSpaceCreator = false;
      _newSpaceNameController.clear();
      _newSpaceAirflowController.clear();
    });
  }

  Future<void> _savePlant(List<Space> spaces) async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    final resolvedSpaceId =
        _selectedSpaceId ?? (spaces.isNotEmpty ? spaces.first.id : null);
    if (resolvedSpaceId == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Create or select a microclimate space first.'),
          ),
        );
      return;
    }

    final sizeText = _potSizeController.text.trim();
    final potSize = sizeText.isEmpty ? null : double.tryParse(sizeText);
    if (sizeText.isNotEmpty && (potSize == null || potSize <= 0)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Enter a valid positive pot size.')),
        );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final dao = ref.read(plantsDaoProvider);
      final nickname = _nicknameController.text.trim();
      final speciesName = _speciesController.text.trim();
      final notes = _notesController.text.trim();
      final normalizedNotes = notes.isEmpty ? null : notes;

      if (_isEditing) {
        final plantId = widget.existingPlant!.id;
        await dao.updatePlantFields(
          plantId,
          PlantsCompanion(
            spaceId: drift.Value(resolvedSpaceId),
            soilMixId: drift.Value(_selectedSoilMixId),
            nickname: drift.Value(nickname),
            speciesName: drift.Value(speciesName),
            coverPhotoPath: drift.Value(_coverPhotoPath),
            potMaterial: drift.Value(_potMaterial),
            potSizeInches: drift.Value(potSize),
            hasDrainage: drift.Value(_hasDrainage),
            wateringMethod: drift.Value(_wateringMethod),
            mistingSensitive: drift.Value(_mistingSensitive),
            petSafe: drift.Value(_petSafe),
            status: drift.Value(_status),
            notes: drift.Value(normalizedNotes),
          ),
        );
        if (mounted) {
          _allowPop = true;
          Navigator.of(context).pop(plantId);
        }
      } else {
        final now = ref.read(todayClockProvider)();
        final plantId = await dao.createPlantWithDefaultSchedule(
          plant: PlantsCompanion.insert(
            spaceId: resolvedSpaceId,
            soilMixId: drift.Value(_selectedSoilMixId),
            nickname: nickname,
            speciesName: speciesName,
            coverPhotoPath: drift.Value(_coverPhotoPath),
            potMaterial: _potMaterial,
            potSizeInches: drift.Value(potSize),
            hasDrainage: drift.Value(_hasDrainage),
            wateringMethod: _wateringMethod,
            mistingSensitive: drift.Value(_mistingSensitive),
            petSafe: drift.Value(_petSafe),
            status: drift.Value(_status),
            notes: drift.Value(normalizedNotes),
          ),
          wateringIntervalDays: _wateringIntervalDays,
          now: now,
        );
        if (mounted) {
          _allowPop = true;
          Navigator.of(context).pop(plantId);
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final spaces = ref.watch(spacesStreamProvider).asData?.value ?? const [];
    final soilMixes =
        ref.watch(soilMixesStreamProvider).asData?.value ??
        const <SoilMixWithIngredients>[];
    final photoService = ref.watch(photoStorageServiceProvider);

    final activeSpaceId =
        _selectedSpaceId != null && spaces.any((s) => s.id == _selectedSpaceId)
        ? _selectedSpaceId
        : (spaces.isNotEmpty ? spaces.first.id : null);

    final matchingEntries = PlantEncyclopedia.filter(query: _starterQuery);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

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
                              _isEditing ? 'Edit Plant' : 'Add Plant',
                              style: LeafiaTypography.headlineMd,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close',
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
                          _buildStarterLibrarySection(matchingEntries),
                          const SizedBox(height: LeafiaSpacing.gutterLg),
                          _buildPhotoSection(photoService),
                          const SizedBox(height: LeafiaSpacing.gutterLg),
                          _buildIdentitySection(),
                          const SizedBox(height: LeafiaSpacing.gutterLg),
                          _buildSpaceSection(spaces, activeSpaceId),
                          const SizedBox(height: LeafiaSpacing.gutterLg),
                          _buildSoilMixSection(soilMixes),
                          const SizedBox(height: LeafiaSpacing.gutterLg),
                          _buildPotSection(),
                          const SizedBox(height: LeafiaSpacing.gutterLg),
                          _buildWateringSection(),
                          const SizedBox(height: LeafiaSpacing.gutterLg),
                          _buildSafetyStatusNotesSection(),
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
                      key: const ValueKey('save-plant-button'),
                      label: _isEditing ? 'Save Changes' : 'Save Plant',
                      icon: Icons.check_rounded,
                      backgroundColor: context.leafia.forestGreen,
                      foregroundColor: context.leafia.onForestGreen,
                      lipColor: context.leafia.forestGreenLip,
                      expand: true,
                      onPressed: _isSaving ? null : () => _savePlant(spaces),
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

  Widget _buildStarterLibrarySection(List<PlantEncyclopediaEntry> entries) {
    return _FormSectionCard(
      title: 'Quick Pick from Plant Encyclopedia',
      subtitle:
          'Tap any of ${PlantEncyclopedia.all.length} houseplants to autofill defaults — everything stays editable.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const ValueKey('starter-library-search'),
            controller: _starterSearchController,
            onChanged: (value) => setState(() => _starterQuery = value),
            decoration: InputDecoration(
              hintText: 'Search Monstera, Pothos, Calathea...',
              prefixIcon: Icon(
                Icons.search_rounded,
                color: context.leafia.forestGreen,
                size: 20,
              ),
              suffixIcon: _starterQuery.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear library search',
                      onPressed: () {
                        _starterSearchController.clear();
                        setState(() => _starterQuery = '');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: LeafiaSpacing.gutterSm),
              child: Text(
                'No encyclopedia presets match that search — enter custom details below.',
                style: LeafiaTypography.bodySm,
              ),
            )
          else
            SizedBox(
              height:
                  30.0 +
                  56.0 *
                      (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(
                        1.0,
                        2.5,
                      ),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: entries.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: LeafiaSpacing.gutterSm),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  final isSelected =
                      _selectedEntry?.speciesKey == entry.speciesKey;
                  return InkWell(
                    borderRadius: LeafiaRadii.borderMd,
                    onTap: () => _applyEncyclopediaEntry(entry),
                    child: AnimatedContainer(
                      duration: LeafiaMotion.tapPressDuration,
                      curve: LeafiaMotion.tapPressCurve,
                      width: 214,
                      padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? context.leafia.sageTint
                            : context.leafia.surfaceSubtle,
                        borderRadius: LeafiaRadii.borderMd,
                        border: Border.all(
                          color: isSelected
                              ? context.leafia.forestGreen
                              : context.leafia.outlineSubtle,
                          width: isSelected ? 1.5 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: context.leafia.sageTint,
                              borderRadius: LeafiaRadii.borderSm,
                              border: Border.all(
                                color: context.leafia.outlineSubtle,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: LeafiaRadii.borderSm,
                              child: SpeciesReferencePhoto(
                                assetPath: entry.referencePhotoAsset,
                                cacheWidth: 132,
                                fallbackIconSize: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: LeafiaSpacing.gutterSm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  entry.commonName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: LeafiaTypography.labelLg.copyWith(
                                    color: isSelected
                                        ? context.leafia.onSageTint
                                        : context.leafia.onSurfaceCard,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  entry.speciesName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: LeafiaTypography.bodySm,
                                ),
                                const SizedBox(height: LeafiaSpacing.gutterXs),
                                Text(
                                  'Every ${entry.defaultWateringDays}d • ${entry.defaultPotMaterial.displayName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: LeafiaTypography.tabular(
                                    LeafiaTypography.labelSm,
                                  ).copyWith(color: context.leafia.forestGreen),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          if (_selectedEntry != null) ...[
            const SizedBox(height: LeafiaSpacing.gutterSm),
            Container(
              padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
              decoration: BoxDecoration(
                color: context.leafia.sageTint,
                borderRadius: LeafiaRadii.borderBase,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.tips_and_updates_outlined,
                    size: 16,
                    color: context.leafia.forestGreen,
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  Expanded(
                    child: Text(
                      _selectedEntry!.careTip,
                      style: LeafiaTypography.bodySm.copyWith(
                        color: context.leafia.onSageTint,
                      ),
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

  Widget _buildPhotoSection(PhotoStorageService photoService) {
    return _FormSectionCard(
      title: 'Cover Photo',
      child: Row(
        children: [
          ClipRRect(
            borderRadius: LeafiaRadii.borderMd,
            child: SizedBox(
              width: 72,
              height: 72,
              child: _SheetPhotoPreview(
                photoPath: _coverPhotoPath,
                fallbackAssetPath:
                    _selectedEntry?.referencePhotoAsset ??
                    PlantEncyclopedia.referencePhotoFor(
                      speciesName: _speciesController.text,
                      commonName: _nicknameController.text,
                    ),
                photoService: photoService,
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
                if (_coverPhotoPath != null)
                  TactileButton.subtle(
                    label: 'Remove',
                    icon: Icons.delete_outline_rounded,
                    compact: true,
                    onPressed: () => setState(() => _coverPhotoPath = null),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIdentitySection() {
    return _FormSectionCard(
      title: 'Identity',
      child: Column(
        children: [
          TextFormField(
            key: const ValueKey('plant-nickname-field'),
            controller: _nicknameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nickname',
              hintText: 'e.g. Monstera Adansonii',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter a plant nickname';
              }
              return null;
            },
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          TextFormField(
            key: const ValueKey('plant-species-field'),
            controller: _speciesController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Species Name',
              hintText: 'e.g. Monstera adansonii',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter a species name';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSpaceSection(List<Space> spaces, int? activeSpaceId) {
    final mustCreateSpace = spaces.isEmpty || _showInlineSpaceCreator;
    return _FormSectionCard(
      title: 'Microclimate Space',
      trailing: spaces.isNotEmpty && !_showInlineSpaceCreator
          ? TextButton.icon(
              onPressed: () => setState(() => _showInlineSpaceCreator = true),
              icon: Icon(
                Icons.add_rounded,
                size: 18,
                color: context.leafia.forestGreen,
              ),
              label: Text(
                'New Space',
                style: LeafiaTypography.labelSm.copyWith(
                  color: context.leafia.forestGreen,
                ),
              ),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (spaces.isNotEmpty)
            Wrap(
              spacing: LeafiaSpacing.gutterSm,
              runSpacing: LeafiaSpacing.gutterSm,
              children: [
                for (final space in spaces)
                  ChoiceChip(
                    label: Text(space.name),
                    selected: activeSpaceId == space.id,
                    selectedColor: context.leafia.sageTint,
                    backgroundColor: context.leafia.surfaceSubtle,
                    side: BorderSide(
                      color: activeSpaceId == space.id
                          ? context.leafia.forestGreen
                          : context.leafia.outlineSubtle,
                    ),
                    labelStyle: LeafiaTypography.labelSm.copyWith(
                      color: activeSpaceId == space.id
                          ? context.leafia.onSageTint
                          : context.leafia.onSurfaceSubtle,
                    ),
                    onSelected: (_) =>
                        setState(() => _selectedSpaceId = space.id),
                  ),
              ],
            ),
          if (mustCreateSpace) ...[
            if (spaces.isNotEmpty)
              const SizedBox(height: LeafiaSpacing.gutterMd),
            Container(
              padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
              decoration: BoxDecoration(
                color: context.leafia.surfaceSubtle,
                borderRadius: LeafiaRadii.borderMd,
                border: Border.all(color: context.leafia.sageBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    spaces.isEmpty
                        ? 'Create your first space to place this plant'
                        : 'Add a new space',
                    style: LeafiaTypography.labelLg,
                  ),
                  const SizedBox(height: LeafiaSpacing.gutterSm),
                  TextField(
                    key: const ValueKey('inline-space-name-field'),
                    controller: _newSpaceNameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Space Name',
                      hintText: 'e.g. Shaded Veranda',
                    ),
                  ),
                  const SizedBox(height: LeafiaSpacing.gutterSm),
                  Wrap(
                    spacing: LeafiaSpacing.gutterSm,
                    runSpacing: LeafiaSpacing.gutterXs,
                    children: [
                      for (final level in LightLevel.values)
                        ChoiceChip(
                          label: Text(level.displayName),
                          selected: _newSpaceLight == level,
                          selectedColor: context.leafia.sageTint,
                          backgroundColor: context.leafia.surfaceCard,
                          onSelected: (_) =>
                              setState(() => _newSpaceLight = level),
                        ),
                    ],
                  ),
                  const SizedBox(height: LeafiaSpacing.gutterSm),
                  TextField(
                    controller: _newSpaceAirflowController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Airflow Note (optional)',
                      hintText: 'e.g. High Airflow',
                    ),
                  ),
                  const SizedBox(height: LeafiaSpacing.gutterMd),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (spaces.isNotEmpty) ...[
                        TactileButton.subtle(
                          label: 'Cancel',
                          compact: true,
                          onPressed: () =>
                              setState(() => _showInlineSpaceCreator = false),
                        ),
                        const SizedBox(width: LeafiaSpacing.gutterSm),
                      ],
                      TactileButton(
                        label: 'Create Space',
                        compact: true,
                        backgroundColor: context.leafia.forestGreen,
                        foregroundColor: context.leafia.onForestGreen,
                        lipColor: context.leafia.forestGreenLip,
                        onPressed: () => _createInlineSpace(spaces.length),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSoilMixSection(List<SoilMixWithIngredients> soilMixes) {
    return _FormSectionCard(
      title: 'Soil Mix',
      subtitle: soilMixes.isEmpty
          ? 'You can assign a custom soil recipe later in the Recipes tab.'
          : null,
      child: Wrap(
        spacing: LeafiaSpacing.gutterSm,
        runSpacing: LeafiaSpacing.gutterSm,
        children: [
          ChoiceChip(
            label: const Text('None'),
            selected: _selectedSoilMixId == null,
            selectedColor: context.leafia.sageTint,
            backgroundColor: context.leafia.surfaceSubtle,
            side: BorderSide(
              color: _selectedSoilMixId == null
                  ? context.leafia.forestGreen
                  : context.leafia.outlineSubtle,
            ),
            labelStyle: LeafiaTypography.labelSm.copyWith(
              color: _selectedSoilMixId == null
                  ? context.leafia.onSageTint
                  : context.leafia.onSurfaceSubtle,
            ),
            onSelected: (_) => setState(() => _selectedSoilMixId = null),
          ),
          for (final item in soilMixes)
            ChoiceChip(
              label: Text(item.mix.name),
              selected: _selectedSoilMixId == item.mix.id,
              selectedColor: context.leafia.sageTint,
              backgroundColor: context.leafia.surfaceSubtle,
              side: BorderSide(
                color: _selectedSoilMixId == item.mix.id
                    ? context.leafia.forestGreen
                    : context.leafia.outlineSubtle,
              ),
              labelStyle: LeafiaTypography.labelSm.copyWith(
                color: _selectedSoilMixId == item.mix.id
                    ? context.leafia.onSageTint
                    : context.leafia.onSurfaceSubtle,
              ),
              onSelected: (_) =>
                  setState(() => _selectedSoilMixId = item.mix.id),
            ),
        ],
      ),
    );
  }

  Widget _buildPotSection() {
    return _FormSectionCard(
      title: 'Pot & Container',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterSm,
            children: [
              for (final material in PotMaterial.values)
                ChoiceChip(
                  label: Text(material.displayName),
                  selected: _potMaterial == material,
                  selectedColor: context.leafia.terracottaTint,
                  backgroundColor: context.leafia.surfaceSubtle,
                  side: BorderSide(
                    color: _potMaterial == material
                        ? context.leafia.terracottaDeep
                        : context.leafia.outlineSubtle,
                  ),
                  labelStyle: LeafiaTypography.labelSm.copyWith(
                    color: _potMaterial == material
                        ? context.leafia.onTerracottaTint
                        : context.leafia.onSurfaceSubtle,
                  ),
                  onSelected: (_) => setState(() => _potMaterial = material),
                ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          TextFormField(
            key: const ValueKey('pot-size-field'),
            controller: _potSizeController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: LeafiaTypography.tabular(LeafiaTypography.bodyMd),
            decoration: const InputDecoration(
              labelText: 'Pot Diameter (inches)',
              hintText: 'e.g. 6',
              suffixText: 'in',
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Has Drainage Hole',
              style: LeafiaTypography.bodyMd,
            ),
            activeThumbColor: context.leafia.forestGreen,
            activeTrackColor: context.leafia.sageTint,
            value: _hasDrainage,
            onChanged: (value) => setState(() => _hasDrainage = value),
          ),
        ],
      ),
    );
  }

  Widget _buildWateringSection() {
    return _FormSectionCard(
      title: 'Watering',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterSm,
            children: [
              for (final method in WateringMethod.values)
                ChoiceChip(
                  label: Text(method.displayName),
                  selected: _wateringMethod == method,
                  selectedColor: context.leafia.waterTint,
                  backgroundColor: context.leafia.surfaceSubtle,
                  side: BorderSide(
                    color: _wateringMethod == method
                        ? context.leafia.waterBlueDeep
                        : context.leafia.outlineSubtle,
                  ),
                  labelStyle: LeafiaTypography.labelSm.copyWith(
                    color: _wateringMethod == method
                        ? context.leafia.onWaterTint
                        : context.leafia.onSurfaceSubtle,
                  ),
                  onSelected: (_) => setState(() => _wateringMethod = method),
                ),
            ],
          ),
          if (!_isEditing) ...[
            const SizedBox(height: LeafiaSpacing.gutterMd),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: LeafiaSpacing.gutterMd,
                vertical: LeafiaSpacing.gutterSm,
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
                      'Water every $_wateringIntervalDays ${_wateringIntervalDays == 1 ? 'day' : 'days'}',
                      key: const ValueKey('watering-interval-label'),
                      style: LeafiaTypography.tabular(
                        LeafiaTypography.labelLg,
                      ).copyWith(color: context.leafia.onWaterTint),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Decrease watering days',
                    onPressed: _wateringIntervalDays > 1
                        ? () => setState(() => _wateringIntervalDays -= 1)
                        : null,
                    icon: Icon(
                      Icons.remove_circle_outline_rounded,
                      color: context.leafia.waterBlueDeep,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Increase watering days',
                    onPressed: _wateringIntervalDays < 90
                        ? () => setState(() => _wateringIntervalDays += 1)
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
          const SizedBox(height: LeafiaSpacing.gutterSm),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Misting Sensitive Foliage',
              style: LeafiaTypography.bodyMd,
            ),
            subtitle: const Text(
              'Avoid wet crowns or leaf spots on fuzzy/succulent leaves.',
              style: LeafiaTypography.bodySm,
            ),
            activeThumbColor: context.leafia.forestGreen,
            activeTrackColor: context.leafia.sageTint,
            value: _mistingSensitive,
            onChanged: (value) => setState(() => _mistingSensitive = value),
          ),
        ],
      ),
    );
  }

  Widget _buildSafetyStatusNotesSection() {
    return _FormSectionCard(
      title: 'Safety, Status & Notes',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Pet Safety', style: LeafiaTypography.labelSm),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterSm,
            children: [
              _buildPetSafetyChip(label: 'Unknown', value: null),
              _buildPetSafetyChip(label: 'Pet Safe', value: true),
              _buildPetSafetyChip(label: 'Toxic to Pets', value: false),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          const Text('Health Status', style: LeafiaTypography.labelSm),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterSm,
            children: [
              for (final status in PlantStatus.values)
                ChoiceChip(
                  label: Text(status.displayName),
                  selected: _status == status,
                  selectedColor: context.leafia.sageTint,
                  backgroundColor: context.leafia.surfaceSubtle,
                  side: BorderSide(
                    color: _status == status
                        ? context.leafia.forestGreen
                        : context.leafia.outlineSubtle,
                  ),
                  labelStyle: LeafiaTypography.labelSm.copyWith(
                    color: _status == status
                        ? context.leafia.onSageTint
                        : context.leafia.onSurfaceSubtle,
                  ),
                  onSelected: (_) => setState(() => _status = status),
                ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          TextFormField(
            key: const ValueKey('plant-notes-field'),
            controller: _notesController,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Care Notes (optional)',
              hintText: 'Repotting history, fertilizer preferences, light tweaks...',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPetSafetyChip({required String label, required bool? value}) {
    final selected = _petSafe == value;
    final activeBg = value == false
        ? context.leafia.terracottaTint
        : context.leafia.sageTint;
    final activeFg = value == false
        ? context.leafia.onTerracottaTint
        : context.leafia.onSageTint;
    final activeBorder = value == false
        ? context.leafia.terracottaDeep
        : context.leafia.forestGreen;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: activeBg,
      backgroundColor: context.leafia.surfaceSubtle,
      side: BorderSide(
        color: selected ? activeBorder : context.leafia.outlineSubtle,
      ),
      labelStyle: LeafiaTypography.labelSm.copyWith(
        color: selected ? activeFg : context.leafia.onSurfaceSubtle,
      ),
      onSelected: (_) => setState(() => _petSafe = value),
    );
  }
}

class _FormSectionCard extends StatelessWidget {
  const _FormSectionCard({
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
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
              Row(
                children: [
                  Expanded(
                    child: Text(title, style: LeafiaTypography.titleMd),
                  ),
                  ?trailing,
                ],
              ),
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

class _SheetPhotoPreview extends StatelessWidget {
  const _SheetPhotoPreview({
    required this.photoPath,
    required this.photoService,
    this.fallbackAssetPath,
  });

  final String? photoPath;
  final String? fallbackAssetPath;
  final PhotoStorageService photoService;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return PlantPhotoBox(
      photoPath: photoPath,
      fallbackAssetPath: fallbackAssetPath,
      cacheWidth: (72 * dpr).round(),
      fallbackColor: palette.sageTint,
      fallbackIconColor: palette.forestGreen,
      fallbackIconSize: 32,
    );
  }
}
