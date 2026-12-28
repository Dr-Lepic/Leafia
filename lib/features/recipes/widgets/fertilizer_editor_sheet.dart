import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the modal bottom sheet to create or edit a saved fertilizer.
Future<void> showFertilizerEditorSheet(
  BuildContext context, {
  Fertilizer? existingFertilizer,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => FertilizerEditorSheet(
      existingFertilizer: existingFertilizer,
    ),
  );
}

class FertilizerEditorSheet extends ConsumerStatefulWidget {
  const FertilizerEditorSheet({super.key, this.existingFertilizer});

  final Fertilizer? existingFertilizer;

  @override
  ConsumerState<FertilizerEditorSheet> createState() =>
      _FertilizerEditorSheetState();
}

class _FertilizerEditorSheetState extends ConsumerState<FertilizerEditorSheet> {
  final _nameController = TextEditingController();
  final _npkController = TextEditingController();
  final _dilutionController = TextEditingController();
  final _notesController = TextEditingController();
  bool _isSaving = false;

  bool get _isEditing => widget.existingFertilizer != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingFertilizer;
    if (existing != null) {
      _nameController.text = existing.name;
      _npkController.text = existing.npkRatio ?? '';
      _dilutionController.text = existing.defaultDilution ?? '';
      _notesController.text = existing.notes ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _npkController.dispose();
    _dilutionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _nullIfBlank(String raw) {
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _isSaving) return;

    setState(() => _isSaving = true);
    try {
      final dao = ref.read(recipesDaoProvider);
      final npk = _nullIfBlank(_npkController.text);
      final dilution = _nullIfBlank(_dilutionController.text);
      final notes = _nullIfBlank(_notesController.text);
      final existing = widget.existingFertilizer;

      if (existing == null) {
        await dao.createFertilizer(
          FertilizersCompanion.insert(
            name: name,
            npkRatio: drift.Value(npk),
            defaultDilution: drift.Value(dilution),
            notes: drift.Value(notes),
          ),
        );
      } else {
        await dao.updateFertilizer(
          FertilizersCompanion(
            id: drift.Value(existing.id),
            name: drift.Value(name),
            npkRatio: drift.Value(npk),
            defaultDilution: drift.Value(dilution),
            notes: drift.Value(notes),
            createdAt: drift.Value(existing.createdAt),
          ),
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              existing == null ? 'Saved fertilizer "$name"' : 'Updated "$name"',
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
    final existing = widget.existingFertilizer;
    if (existing == null || _isSaving) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.leafia.surfaceCard,
        title: const Text(
          'Delete Fertilizer?',
          style: LeafiaTypography.headlineMd,
        ),
        content: Text(
          'Delete "${existing.name}" from your nutrition library? Existing care logs will be preserved.',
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
      await ref.read(recipesDaoProvider).deleteFertilizer(existing.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Deleted "${existing.name}"')),
        );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSave = _nameController.text.trim().isNotEmpty && !_isSaving;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Material(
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
                        _isEditing ? 'Edit Fertilizer' : 'New Fertilizer',
                        style: LeafiaTypography.headlineMd,
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'Close',
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).pop(),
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
                TextField(
                  key: const ValueKey('fertilizer-name-field'),
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Fertilizer Name',
                    hintText: 'e.g., NPK 12-16-22',
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterMd),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('fertilizer-npk-field'),
                        controller: _npkController,
                        style: LeafiaTypography.tabular(
                          LeafiaTypography.bodyMd,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'NPK Ratio',
                          hintText: '12-16-22',
                        ),
                      ),
                    ),
                    const SizedBox(width: LeafiaSpacing.gutterMd),
                    Expanded(
                      child: TextField(
                        key: const ValueKey('fertilizer-dilution-field'),
                        controller: _dilutionController,
                        style: LeafiaTypography.tabular(
                          LeafiaTypography.bodyMd,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Default Dilution',
                          hintText: '1.5g/L or 5ml/L',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: LeafiaSpacing.gutterMd),
                TextField(
                  key: const ValueKey('fertilizer-notes-field'),
                  controller: _notesController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    hintText: 'e.g., Apply half-strength during cooler months',
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterLg),
                TactileButton(
                  key: const ValueKey('save-fertilizer-button'),
                  label: _isEditing ? 'Save Changes' : 'Save Fertilizer',
                  icon: Icons.check_rounded,
                  backgroundColor: context.leafia.forestGreen,
                  foregroundColor: context.leafia.onForestGreen,
                  lipColor: context.leafia.forestGreenLip,
                  expand: true,
                  onPressed: canSave ? _save : null,
                ),
                if (_isEditing) ...[
                  const SizedBox(height: LeafiaSpacing.gutterSm),
                  SizedBox(
                    height: 48,
                    child: TextButton.icon(
                      key: const ValueKey('delete-fertilizer-button'),
                      onPressed: _isSaving ? null : _confirmAndDelete,
                      style: TextButton.styleFrom(
                        foregroundColor: context.leafia.terracottaDeep,
                        shape: RoundedRectangleBorder(
                          borderRadius: LeafiaRadii.borderFull,
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Delete Fertilizer'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
}
