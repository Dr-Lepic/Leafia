import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/soil_mix_validator.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/core/widgets/unsaved_changes_dialog.dart';
import 'package:leafia/data/db/daos/recipes_dao.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/features/recipes/widgets/animated_ratio_bar.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the modal bottom sheet to create or edit a custom soil mix recipe.
Future<void> showSoilMixEditorSheet(
  BuildContext context, {
  SoilMixWithIngredients? existingMix,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => SoilMixEditorSheet(existingMix: existingMix),
  );
}

class SoilMixEditorSheet extends ConsumerStatefulWidget {
  const SoilMixEditorSheet({super.key, this.existingMix});

  final SoilMixWithIngredients? existingMix;

  @override
  ConsumerState<SoilMixEditorSheet> createState() => _SoilMixEditorSheetState();
}

class _IngredientDraft {
  _IngredientDraft({
    required this.id,
    required String name,
    required this.percentage,
    required this.colorHex,
  }) : nameController = TextEditingController(text: name),
       pctController = TextEditingController(text: '$percentage');

  final int id;
  final TextEditingController nameController;
  final TextEditingController pctController;
  int percentage;
  String colorHex;

  void setPercentage(int value) {
    percentage = value;
    final text = '$value';
    if (pctController.text != text) {
      pctController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  void dispose() {
    nameController.dispose();
    pctController.dispose();
  }
}

class _SoilMixEditorSheetState extends ConsumerState<SoilMixEditorSheet> {
  final _nameController = TextEditingController();
  final _notesController = TextEditingController();
  final List<_IngredientDraft> _rows = [];
  int _nextRowId = 1;
  bool _isSaving = false;
  bool _allowPop = false;
  bool _isPromptingDiscard = false;
  bool _wasDirty = false;
  late String _initialDraftSignature;

  bool get _isEditing => widget.existingMix != null;

  String _currentDraftSignature() {
    final rowsSignature = _rows
        .map(
          (row) =>
              '${row.nameController.text}|${row.percentage}|${row.colorHex}',
        )
        .join(';;');
    return '${_nameController.text}\u001f${_notesController.text}\u001f$rowsSignature';
  }

  bool get _hasUnsavedChanges =>
      _currentDraftSignature() != _initialDraftSignature;

  void _syncDirtyState() {
    final dirty = _hasUnsavedChanges;
    if (dirty != _wasDirty && mounted) {
      setState(() => _wasDirty = dirty);
    }
  }

  void _attachRowListeners(_IngredientDraft row) {
    row.nameController.addListener(_syncDirtyState);
    row.pctController.addListener(_syncDirtyState);
  }

  void _detachRowListeners(_IngredientDraft row) {
    row.nameController.removeListener(_syncDirtyState);
    row.pctController.removeListener(_syncDirtyState);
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
    final existing = widget.existingMix;
    if (existing != null) {
      _nameController.text = existing.mix.name;
      _notesController.text = existing.mix.notes ?? '';
      for (final ingredient in existing.ingredients) {
        _rows.add(
          _IngredientDraft(
            id: _nextRowId++,
            name: ingredient.ingredientName,
            percentage: ingredient.percentage,
            colorHex: ingredient.colorHex,
          ),
        );
      }
    }

    if (_rows.isEmpty) {
      _rows.addAll([
        _IngredientDraft(
          id: _nextRowId++,
          name: '',
          percentage: 60,
          colorHex: SoilIngredientPalette.hexAt(0),
        ),
        _IngredientDraft(
          id: _nextRowId++,
          name: '',
          percentage: 40,
          colorHex: SoilIngredientPalette.hexAt(1),
        ),
      ]);
    }
    _initialDraftSignature = _currentDraftSignature();
    _nameController.addListener(_syncDirtyState);
    _notesController.addListener(_syncDirtyState);
    for (final row in _rows) {
      _attachRowListeners(row);
    }
  }

  @override
  void dispose() {
    _nameController.removeListener(_syncDirtyState);
    _notesController.removeListener(_syncDirtyState);
    _nameController.dispose();
    _notesController.dispose();
    for (final row in _rows) {
      _detachRowListeners(row);
      row.dispose();
    }
    super.dispose();
  }

  List<SoilMixIngredientInput> _buildInputs() {
    return _rows
        .map(
          (row) => SoilMixIngredientInput(
            ingredientName: row.nameController.text,
            percentage: row.percentage,
            colorHex: row.colorHex,
          ),
        )
        .toList(growable: false);
  }

  void _addIngredientRow() {
    HapticFeedback.selectionClick();
    final currentTotal = _rows.fold<int>(0, (sum, r) => sum + r.percentage);
    final remaining = 100 - currentTotal;
    final defaultPct = remaining > 0 ? remaining : 10;
    setState(() {
      final newRow = _IngredientDraft(
        id: _nextRowId++,
        name: '',
        percentage: defaultPct.clamp(1, 100),
        colorHex: SoilIngredientPalette.hexAt(_rows.length),
      );
      _attachRowListeners(newRow);
      _rows.add(newRow);
    });
  }

  void _removeIngredientRow(int index) {
    if (_rows.length <= 1) return;
    HapticFeedback.selectionClick();
    setState(() {
      final removed = _rows.removeAt(index);
      _detachRowListeners(removed);
      removed.dispose();
    });
  }

  void _cycleColor(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      final row = _rows[index];
      row.colorHex = SoilIngredientPalette.nextSwatch(row.colorHex).hex;
    });
  }

  void _stepPercentage(int index, int delta) {
    HapticFeedback.selectionClick();
    setState(() {
      final row = _rows[index];
      row.setPercentage((row.percentage + delta).clamp(1, 100));
    });
  }

  void _autoBalanceTo100() {
    if (_rows.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() {
      final total = _rows.fold<int>(0, (sum, r) => sum + r.percentage);
      if (total == 100) return;

      if (total <= 0) {
        final base = 100 ~/ _rows.length;
        var remainder = 100 - (base * _rows.length);
        for (final row in _rows) {
          final extra = remainder > 0 ? 1 : 0;
          remainder = remainder > 0 ? remainder - 1 : 0;
          row.setPercentage((base + extra).clamp(1, 100));
        }
        return;
      }

      if (total < 100) {
        final deficit = 100 - total;
        final target = _rows.last;
        final updated = (target.percentage + deficit).clamp(1, 100);
        target.setPercentage(updated);
        // If clamping still leaves a tiny deficit, distribute from front.
        var leftover =
            100 - _rows.fold<int>(0, (sum, r) => sum + r.percentage);
        for (var i = 0; i < _rows.length && leftover > 0; i++) {
          final room = 100 - _rows[i].percentage;
          if (room > 0) {
            final add = leftover < room ? leftover : room;
            _rows[i].setPercentage(_rows[i].percentage + add);
            leftover -= add;
          }
        }
        return;
      }

      // total > 100: scale proportionally while keeping every row >= 1.
      final scaled = <int>[];
      var sumScaled = 0;
      for (final row in _rows) {
        final v = ((row.percentage * 100) / total).floor().clamp(1, 100);
        scaled.add(v);
        sumScaled += v;
      }

      var diff = 100 - sumScaled;
      while (diff != 0) {
        if (diff > 0) {
          var bestIdx = 0;
          for (var i = 1; i < scaled.length; i++) {
            if (scaled[i] > scaled[bestIdx] && scaled[i] < 100) {
              bestIdx = i;
            }
          }
          scaled[bestIdx] += 1;
          diff -= 1;
        } else {
          var bestIdx = -1;
          for (var i = 0; i < scaled.length; i++) {
            if (scaled[i] > 1 &&
                (bestIdx == -1 || scaled[i] > scaled[bestIdx])) {
              bestIdx = i;
            }
          }
          if (bestIdx == -1) break;
          scaled[bestIdx] -= 1;
          diff += 1;
        }
      }

      for (var i = 0; i < _rows.length; i++) {
        _rows[i].setPercentage(scaled[i]);
      }
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final inputs = _buildInputs();
    final validation = SoilMixValidator.validate(
      mixName: _nameController.text,
      ingredients: inputs,
    );
    if (!validation.isValid) return;

    setState(() => _isSaving = true);
    try {
      final dao = ref.read(recipesDaoProvider);
      final name = _nameController.text.trim();
      final notes = _notesController.text.trim();
      final existing = widget.existingMix;

      if (existing == null) {
        await dao.createSoilMix(
          name: name,
          notes: notes.isEmpty ? null : notes,
          ingredients: inputs,
        );
      } else {
        await dao.updateSoilMix(
          mixId: existing.mix.id,
          name: name,
          notes: notes.isEmpty ? null : notes,
          ingredients: inputs,
        );
      }

      if (!mounted) return;
      _allowPop = true;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              existing == null
                  ? 'Saved soil recipe "$name"'
                  : 'Updated "$name"',
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _confirmAndDelete() async {
    final existing = widget.existingMix;
    if (existing == null || _isSaving) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.leafia.surfaceCard,
        title: const Text(
          'Delete Soil Recipe?',
          style: LeafiaTypography.headlineMd,
        ),
        content: Text(
          existing.plantCount > 0
              ? 'Delete "${existing.mix.name}"? Plants currently using it will have their soil mix cleared.'
              : 'Delete "${existing.mix.name}" permanently from your saved recipes?',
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

    setState(() => _isSaving = true);
    try {
      await ref.read(recipesDaoProvider).deleteSoilMix(existing.mix.id);
      if (!mounted) return;
      _allowPop = true;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Deleted "${existing.mix.name}"')),
        );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  String _totalBadgeText(int total) {
    if (total == 100) return 'Total: 100%';
    if (total < 100) return 'Total: $total% (add ${100 - total}%)';
    return 'Total: $total% (remove ${total - 100}%)';
  }

  @override
  Widget build(BuildContext context) {
    final inputs = _buildInputs();
    final validation = SoilMixValidator.validate(
      mixName: _nameController.text,
      ingredients: inputs,
    );
    final total = validation.totalPercentage;
    final isTotalValid = total == 100;
    final segments = _rows
        .map(
          (row) => RatioBarSegment(
            label: row.nameController.text,
            percentage: row.percentage,
            colorHex: row.colorHex,
          ),
        )
        .toList(growable: false);

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final canPop = _allowPop || _isSaving || !_hasUnsavedChanges;

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleRequestClose();
      },
      child: Material(
        color: context.leafia.canvas,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(LeafiaRadii.xl),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  LeafiaSpacing.pageMargin,
                  LeafiaSpacing.gutterSm,
                  LeafiaSpacing.pageMargin,
                  LeafiaSpacing.section,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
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
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _isEditing ? 'Edit Soil Recipe' : 'New Soil Recipe',
                            style: LeafiaTypography.headlineMd,
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: 'Close',
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _handleRequestClose,
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: Center(
                                child: Icon(
                                  Icons.close_rounded,
                                  color: context.leafia.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                const SizedBox(height: LeafiaSpacing.gutterMd),
                // Live Ratio Preview Card
                Container(
                  padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
                  decoration: BoxDecoration(
                    color: context.leafia.surfaceCard,
                    borderRadius: LeafiaRadii.borderLg,
                    border: Border.all(
                      color: isTotalValid
                          ? context.leafia.sageBorder
                          : context.leafia.terracottaClay,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: LeafiaSpacing.gutterSm,
                        runSpacing: LeafiaSpacing.gutterXs,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            key: const ValueKey('soil-mix-total-badge'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: LeafiaSpacing.gutterSm,
                              vertical: LeafiaSpacing.gutterXs,
                            ),
                            decoration: BoxDecoration(
                              color: isTotalValid
                                  ? context.leafia.sageTint
                                  : context.leafia.terracottaTint,
                              borderRadius: LeafiaRadii.borderFull,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isTotalValid
                                      ? Icons.check_circle_rounded
                                      : Icons.error_outline_rounded,
                                  size: 16,
                                  color: isTotalValid
                                      ? context.leafia.successLeaf
                                      : context.leafia.terracottaDeep,
                                ),
                                const SizedBox(width: LeafiaSpacing.gutterXs),
                                Text(
                                  _totalBadgeText(total),
                                  style: LeafiaTypography.tabular(
                                    LeafiaTypography.labelSm,
                                  ).copyWith(
                                    color: isTotalValid
                                        ? context.leafia.successLeaf
                                        : context.leafia.terracottaDeep,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!isTotalValid)
                            Semantics(
                              button: true,
                              label: 'Auto-balance percentages to 100%',
                              child: InkWell(
                                key: const ValueKey('auto-balance-button'),
                                borderRadius: LeafiaRadii.borderFull,
                                onTap: _autoBalanceTo100,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 48,
                                  ),
                                  child: Center(
                                    widthFactor: 1.0,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: LeafiaSpacing.gutterMd,
                                        vertical: LeafiaSpacing.gutterXs,
                                      ),
                                      decoration: BoxDecoration(
                                        color: context.leafia.sageTint,
                                        borderRadius: LeafiaRadii.borderFull,
                                        border: Border.all(
                                          color: context.leafia.sageBorder,
                                        ),
                                      ),
                                      child: Text(
                                        'Auto-balance',
                                        style: LeafiaTypography.labelSm
                                            .copyWith(
                                              color: context.leafia.onSageTint,
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: LeafiaSpacing.gutterMd),
                      AnimatedRatioBar.segments(segments: segments),
                    ],
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterLg),
                TextField(
                  key: const ValueKey('soil-mix-name-field'),
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Recipe Name',
                    hintText: 'e.g., Chunky Aroid Mix',
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterMd),
                TextField(
                  key: const ValueKey('soil-mix-notes-field'),
                  controller: _notesController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    hintText: 'e.g., Airy blend for tropical foliage',
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterLg),
                const Text(
                  'Ingredients',
                  style: LeafiaTypography.titleMd,
                ),
                const SizedBox(height: LeafiaSpacing.gutterSm),
                for (var i = 0; i < _rows.length; i++) ...[
                  _IngredientEditorRow(
                    key: ValueKey('ingredient-row-${_rows[i].id}'),
                    index: i,
                    draft: _rows[i],
                    canRemove: _rows.length > 1,
                    onCycleColor: () => _cycleColor(i),
                    onNameChanged: () => setState(() {}),
                    onPercentageTyped: (value) {
                      setState(() {
                        _rows[i].percentage = value;
                      });
                    },
                    onSliderChanged: (value) {
                      setState(() {
                        _rows[i].setPercentage(value.round().clamp(1, 100));
                      });
                    },
                    onStepDecrement: () => _stepPercentage(i, -5),
                    onStepIncrement: () => _stepPercentage(i, 5),
                    onRemove: () => _removeIngredientRow(i),
                  ),
                  const SizedBox(height: LeafiaSpacing.gutterSm),
                ],
                TactileButton.subtle(
                  key: const ValueKey('add-ingredient-button'),
                  label: 'Add Ingredient',
                  icon: Icons.add_rounded,
                  expand: true,
                  onPressed: _addIngredientRow,
                ),
                if (!validation.isValid) ...[
                  const SizedBox(height: LeafiaSpacing.gutterMd),
                  Container(
                    key: const ValueKey('soil-mix-validation-banner'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: LeafiaSpacing.gutterMd,
                      vertical: LeafiaSpacing.gutterSm,
                    ),
                    decoration: BoxDecoration(
                      color: context.leafia.terracottaTint,
                      borderRadius: LeafiaRadii.borderMd,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: context.leafia.terracottaDeep,
                          ),
                        ),
                        const SizedBox(width: LeafiaSpacing.gutterSm),
                        Expanded(
                          child: Text(
                            validation.errors.first,
                            style: LeafiaTypography.bodySm.copyWith(
                              color: context.leafia.onTerracottaTint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: LeafiaSpacing.gutterLg),
                TactileButton(
                  key: const ValueKey('save-soil-mix-button'),
                  label: _isEditing ? 'Save Changes' : 'Save Recipe',
                  icon: Icons.check_rounded,
                  backgroundColor: context.leafia.forestGreen,
                  foregroundColor: context.leafia.onForestGreen,
                  lipColor: context.leafia.forestGreenLip,
                  expand: true,
                  onPressed: validation.isValid && !_isSaving ? _save : null,
                ),
                if (_isEditing) ...[
                  const SizedBox(height: LeafiaSpacing.gutterSm),
                  SizedBox(
                    height: 48,
                    child: TextButton.icon(
                      key: const ValueKey('delete-soil-mix-button'),
                      onPressed: _isSaving ? null : _confirmAndDelete,
                      style: TextButton.styleFrom(
                        foregroundColor: context.leafia.terracottaDeep,
                        shape: RoundedRectangleBorder(
                          borderRadius: LeafiaRadii.borderFull,
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Delete Recipe'),
                    ),
                  ),
                ],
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

class _IngredientEditorRow extends StatelessWidget {
  const _IngredientEditorRow({
    super.key,
    required this.index,
    required this.draft,
    required this.canRemove,
    required this.onCycleColor,
    required this.onNameChanged,
    required this.onPercentageTyped,
    required this.onSliderChanged,
    required this.onStepDecrement,
    required this.onStepIncrement,
    required this.onRemove,
  });

  final int index;
  final _IngredientDraft draft;
  final bool canRemove;
  final VoidCallback onCycleColor;
  final VoidCallback onNameChanged;
  final ValueChanged<int> onPercentageTyped;
  final ValueChanged<double> onSliderChanged;
  final VoidCallback onStepDecrement;
  final VoidCallback onStepIncrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final swatch = SoilIngredientPalette.swatchForHex(draft.colorHex);
    final sliderValue = draft.percentage.clamp(1, 100).toDouble();

    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderLg,
        border: Border.all(color: context.leafia.outlineSubtle),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Semantics(
                button: true,
                label: 'Change color for ingredient ${index + 1}, ${swatch.label}',
                child: InkWell(
                  key: ValueKey('ingredient-color-$index'),
                  customBorder: const CircleBorder(),
                  onTap: onCycleColor,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: swatch.color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: context.leafia.outlineSubtle,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterXs),
              Expanded(
                child: TextField(
                  key: ValueKey('ingredient-name-$index'),
                  controller: draft.nameController,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => onNameChanged(),
                  decoration: InputDecoration(
                    hintText: 'Ingredient ${index + 1} (e.g., Coco Peat)',
                    isDense: true,
                  ),
                ),
              ),
              if (canRemove) ...[
                const SizedBox(width: LeafiaSpacing.gutterXs),
                Semantics(
                  button: true,
                  label: 'Remove ingredient ${index + 1}',
                  child: InkWell(
                    key: ValueKey('remove-ingredient-$index'),
                    customBorder: const CircleBorder(),
                    onTap: onRemove,
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Center(
                        child: Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: context.leafia.terracottaDeep,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Row(
            children: [
              Semantics(
                button: true,
                label: 'Decrease percentage for ingredient ${index + 1}',
                child: InkWell(
                  key: ValueKey('ingredient-dec-$index'),
                  customBorder: const CircleBorder(),
                  onTap: onStepDecrement,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: Icon(
                        Icons.remove_circle_outline_rounded,
                        size: 22,
                        color: context.leafia.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: swatch.color,
                    thumbColor: swatch.color,
                    inactiveTrackColor: context.leafia.surfaceSubtle,
                    overlayColor: swatch.color.withValues(alpha: 0.14),
                  ),
                  child: Slider(
                    key: ValueKey('ingredient-slider-$index'),
                    min: 1,
                    max: 100,
                    divisions: 99,
                    value: sliderValue,
                    onChanged: onSliderChanged,
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'Increase percentage for ingredient ${index + 1}',
                child: InkWell(
                  key: ValueKey('ingredient-inc-$index'),
                  customBorder: const CircleBorder(),
                  onTap: onStepIncrement,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: Icon(
                        Icons.add_circle_outline_rounded,
                        size: 22,
                        color: context.leafia.forestGreen,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterXs),
              SizedBox(
                width:
                    (72 *
                            (MediaQuery.textScalerOf(context).scale(14) / 14)
                                .clamp(1.0, 1.5))
                        .roundToDouble(),
                child: TextField(
                  key: ValueKey('ingredient-pct-$index'),
                  controller: draft.pctController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.end,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  style: LeafiaTypography.tabular(LeafiaTypography.labelLg),
                  onChanged: (raw) {
                    final parsed = int.tryParse(raw) ?? 0;
                    onPercentageTyped(parsed);
                  },
                  decoration: const InputDecoration(
                    suffixText: '%',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: LeafiaSpacing.gutterSm,
                      vertical: LeafiaSpacing.gutterSm,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
