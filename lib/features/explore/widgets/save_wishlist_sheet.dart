import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/plant_encyclopedia.dart';
import 'package:material_ui/material_ui.dart';

/// Opens a modal sheet to create or edit a Wishlist item (optionally pre-filled
/// from a [PlantEncyclopediaEntry] or AI-identified names). Returns the saved
/// Wishlist item ID, or `null` if cancelled.
Future<int?> showSaveWishlistSheet(
  BuildContext context, {
  WishlistItem? existingItem,
  PlantEncyclopediaEntry? encyclopediaEntry,
  String? initialCommonName,
  String? initialSpeciesName,
}) {
  return showModalBottomSheet<int?>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => SaveWishlistSheet(
      existingItem: existingItem,
      encyclopediaEntry: encyclopediaEntry,
      initialCommonName: initialCommonName,
      initialSpeciesName: initialSpeciesName,
    ),
  );
}

class SaveWishlistSheet extends ConsumerStatefulWidget {
  const SaveWishlistSheet({
    super.key,
    this.existingItem,
    this.encyclopediaEntry,
    this.initialCommonName,
    this.initialSpeciesName,
  });

  final WishlistItem? existingItem;
  final PlantEncyclopediaEntry? encyclopediaEntry;
  final String? initialCommonName;
  final String? initialSpeciesName;

  @override
  ConsumerState<SaveWishlistSheet> createState() => _SaveWishlistSheetState();
}

class _SaveWishlistSheetState extends ConsumerState<SaveWishlistSheet> {
  final _formKey = GlobalKey<FormState>();
  final _commonNameController = TextEditingController();
  final _speciesNameController = TextEditingController();
  final _notesController = TextEditingController();

  int? _targetSpaceId;
  WishlistPriority _priority = WishlistPriority.medium;
  bool _isSaving = false;

  bool get _isEditing => widget.existingItem != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingItem;
    final entry = widget.encyclopediaEntry;
    if (existing != null) {
      _commonNameController.text = existing.commonName;
      _speciesNameController.text = existing.speciesName;
      _notesController.text = existing.notes ?? '';
      _targetSpaceId = existing.targetSpaceId;
      _priority = WishlistPriority.fromValue(existing.priority);
    } else if (entry != null) {
      _commonNameController.text = entry.commonName;
      _speciesNameController.text = entry.speciesName;
    } else {
      if (widget.initialCommonName != null &&
          widget.initialCommonName!.trim().isNotEmpty) {
        _commonNameController.text = widget.initialCommonName!.trim();
      }
      if (widget.initialSpeciesName != null &&
          widget.initialSpeciesName!.trim().isNotEmpty) {
        _speciesNameController.text = widget.initialSpeciesName!.trim();
      }
    }
  }

  @override
  void dispose() {
    _commonNameController.dispose();
    _speciesNameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      final dao = ref.read(wishlistDaoProvider);
      final commonName = _commonNameController.text.trim();
      final speciesName = _speciesNameController.text.trim();
      final notes = _notesController.text.trim();
      final normalizedNotes = notes.isEmpty ? null : notes;

      if (_isEditing) {
        final id = widget.existingItem!.id;
        await dao.updateWishlistItemFields(
          id,
          WishlistItemsCompanion(
            commonName: drift.Value(commonName),
            speciesName: drift.Value(speciesName),
            targetSpaceId: drift.Value(_targetSpaceId),
            priority: drift.Value(_priority.value),
            notes: drift.Value(normalizedNotes),
          ),
        );
        if (mounted) Navigator.of(context).pop(id);
      } else {
        final matched =
            widget.encyclopediaEntry ??
            PlantEncyclopedia.findMatch(
              speciesName: speciesName,
              commonName: commonName,
            );
        final id = await dao.createWishlistItem(
          WishlistItemsCompanion.insert(
            speciesKey: drift.Value(matched?.speciesKey),
            commonName: commonName,
            speciesName: speciesName,
            targetSpaceId: drift.Value(_targetSpaceId),
            notes: drift.Value(normalizedNotes),
            priority: drift.Value(_priority.value),
          ),
        );
        if (mounted) Navigator.of(context).pop(id);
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
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final entry =
        widget.encyclopediaEntry ??
        PlantEncyclopedia.byKey(widget.existingItem?.speciesKey);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(LeafiaRadii.xl),
        ),
        child: Container(
          color: context.leafia.canvas,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterSm,
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.section,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                    const SizedBox(height: LeafiaSpacing.gutterSm),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _isEditing ? 'Edit Wishlist Plant' : 'Save to Wishlist',
                            style: LeafiaTypography.headlineMd,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(
                            Icons.close_rounded,
                            color: context.leafia.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    TextFormField(
                      key: const ValueKey('wishlist-common-name-field'),
                      controller: _commonNameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Common Name',
                        hintText: 'e.g. Monstera Thai Constellation',
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty
                          ? 'Enter a common name'
                          : null,
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    TextFormField(
                      key: const ValueKey('wishlist-species-name-field'),
                      controller: _speciesNameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Species Name',
                        hintText: 'e.g. Monstera deliciosa Thai Constellation',
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty
                          ? 'Enter a species name'
                          : null,
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterLg),
                    const Text('Priority', style: LeafiaTypography.labelLg),
                    const SizedBox(height: LeafiaSpacing.gutterSm),
                    Wrap(
                      spacing: LeafiaSpacing.gutterSm,
                      runSpacing: LeafiaSpacing.gutterSm,
                      children: [
                        for (final p in [
                          WishlistPriority.high,
                          WishlistPriority.medium,
                          WishlistPriority.low,
                        ])
                          ChoiceChip(
                            label: Text(p.displayName),
                            selected: _priority == p,
                            selectedColor: context.leafia.sageTint,
                            backgroundColor: context.leafia.surfaceCard,
                            side: BorderSide(
                              color: _priority == p
                                  ? context.leafia.forestGreen
                                  : context.leafia.outlineSubtle,
                            ),
                            labelStyle: LeafiaTypography.labelSm.copyWith(
                              color: _priority == p
                                  ? context.leafia.onSageTint
                                  : context.leafia.onSurfaceSubtle,
                            ),
                            onSelected: (_) => setState(() => _priority = p),
                          ),
                      ],
                    ),
                    if (spaces.isNotEmpty) ...[
                      const SizedBox(height: LeafiaSpacing.gutterLg),
                      const Text(
                        'Target Space (Optional)',
                        style: LeafiaTypography.labelLg,
                      ),
                      const SizedBox(height: LeafiaSpacing.gutterSm),
                      Wrap(
                        spacing: LeafiaSpacing.gutterSm,
                        runSpacing: LeafiaSpacing.gutterSm,
                        children: [
                          ChoiceChip(
                            label: const Text('Any Space'),
                            selected: _targetSpaceId == null,
                            selectedColor: context.leafia.sageTint,
                            backgroundColor: context.leafia.surfaceCard,
                            side: BorderSide(
                              color: _targetSpaceId == null
                                  ? context.leafia.forestGreen
                                  : context.leafia.outlineSubtle,
                            ),
                            onSelected: (_) =>
                                setState(() => _targetSpaceId = null),
                          ),
                          for (final space in spaces)
                            ChoiceChip(
                              label: Text(
                                entry != null && entry.fitsSpace(space)
                                    ? '${space.name} • Fits'
                                    : space.name,
                              ),
                              selected: _targetSpaceId == space.id,
                              selectedColor: context.leafia.sageTint,
                              backgroundColor: context.leafia.surfaceCard,
                              side: BorderSide(
                                color: _targetSpaceId == space.id
                                    ? context.leafia.forestGreen
                                    : context.leafia.outlineSubtle,
                              ),
                              onSelected: (_) =>
                                  setState(() => _targetSpaceId = space.id),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: LeafiaSpacing.gutterLg),
                    TextFormField(
                      key: const ValueKey('wishlist-notes-field'),
                      controller: _notesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Notes (Optional)',
                        hintText: 'Nursery sighting, ideal pot size, price...',
                      ),
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterLg),
                    TactileButton(
                      key: const ValueKey('save-wishlist-button'),
                      label: _isEditing
                          ? 'Save Wishlist Changes'
                          : 'Add to Wishlist',
                      icon: Icons.favorite_rounded,
                      backgroundColor: context.leafia.forestGreen,
                      foregroundColor: context.leafia.onForestGreen,
                      lipColor: context.leafia.forestGreenLip,
                      expand: true,
                      onPressed: _isSaving ? null : _save,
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
}
