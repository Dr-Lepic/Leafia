import 'package:drift/drift.dart' as drift;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/daos/spaces_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/features/plants/widgets/microclimate_space_strip.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the modal Spaces Manager sheet for creating, editing, reordering,
/// and deleting empty microclimate spaces.
Future<void> showSpacesManagerSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const SpacesManagerSheet(),
  );
}

class SpacesManagerSheet extends ConsumerStatefulWidget {
  const SpacesManagerSheet({super.key});

  @override
  ConsumerState<SpacesManagerSheet> createState() => _SpacesManagerSheetState();
}

class _SpacesManagerSheetState extends ConsumerState<SpacesManagerSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _airflowController = TextEditingController();
  LightLevel _selectedLight = LightLevel.brightIndirect;
  bool _showForm = false;
  Space? _editingSpace;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _airflowController.dispose();
    super.dispose();
  }

  void _openCreateForm() {
    setState(() {
      _editingSpace = null;
      _nameController.clear();
      _airflowController.clear();
      _selectedLight = LightLevel.brightIndirect;
      _showForm = true;
    });
  }

  void _openEditForm(Space space) {
    setState(() {
      _editingSpace = space;
      _nameController.text = space.name;
      _airflowController.text = space.airflowNote;
      _selectedLight = space.lightLevel;
      _showForm = true;
    });
  }

  void _closeForm() {
    setState(() {
      _showForm = false;
      _editingSpace = null;
    });
  }

  Future<void> _saveSpace(List<SpaceWithPlantCount> currentSpaces) async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    setState(() => _isSaving = true);
    try {
      final dao = ref.read(spacesDaoProvider);
      final name = _nameController.text.trim();
      final airflow = _airflowController.text.trim();
      final editing = _editingSpace;

      if (editing == null) {
        await dao.createSpace(
          SpacesCompanion.insert(
            name: name,
            lightLevel: _selectedLight,
            airflowNote: drift.Value(airflow),
            sortOrder: drift.Value(currentSpaces.length),
          ),
        );
      } else {
        await dao.updateSpace(
          SpacesCompanion(
            id: drift.Value(editing.id),
            name: drift.Value(name),
            lightLevel: drift.Value(_selectedLight),
            airflowNote: drift.Value(airflow),
            sortOrder: drift.Value(editing.sortOrder),
            createdAt: drift.Value(editing.createdAt),
          ),
        );
      }

      if (!mounted) return;
      _closeForm();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              editing == null ? 'Added space "$name"' : 'Updated "$name"',
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _deleteSpace(SpaceWithPlantCount item) async {
    if (item.plantCount > 0) {
      final count = item.plantCount;
      final plantsLabel = count == 1 ? '1 plant is' : '$count plants are';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Cannot delete "${item.space.name}" while $plantsLabel assigned. Move plants first.',
            ),
          ),
        );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.leafia.surfaceCard,
        title: const Text(
          'Delete Space?',
          style: LeafiaTypography.headlineMd,
        ),
        content: Text(
          'Delete "${item.space.name}" from your spaces?',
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

    final deleted = await ref
        .read(spacesDaoProvider)
        .deleteSpaceIfEmpty(item.space.id);
    if (!mounted) return;

    if (deleted) {
      if (ref.read(myPlantsSpaceFilterProvider) == item.space.id) {
        ref.read(myPlantsSpaceFilterProvider.notifier).clear();
      }
      if (_editingSpace?.id == item.space.id) {
        _closeForm();
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Deleted "${item.space.name}"')),
        );
    } else {
      final count = item.plantCount;
      final plantsLabel = count == 1 ? '1 plant is' : '$count plants are';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Cannot delete "${item.space.name}" while $plantsLabel assigned. Move plants first.',
            ),
          ),
        );
    }
  }

  Future<void> _handleReorder(
    List<SpaceWithPlantCount> spaces,
    int oldIndex,
    int newIndex,
  ) async {
    if (oldIndex == newIndex) return;

    HapticFeedback.lightImpact();
    final reorderedIds = spaces.map((s) => s.space.id).toList();
    final movedId = reorderedIds.removeAt(oldIndex);
    final clampedIndex = newIndex.clamp(0, reorderedIds.length);
    reorderedIds.insert(clampedIndex, movedId);
    await ref.read(spacesDaoProvider).reorderSpaces(reorderedIds);
  }

  @override
  Widget build(BuildContext context) {
    final spacesAsync = ref.watch(spacesWithCountsStreamProvider);
    final spaces = spacesAsync.asData?.value ?? const <SpaceWithPlantCount>[];
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      LeafiaSpacing.gutterMd,
                      LeafiaSpacing.pageMargin,
                      LeafiaSpacing.gutterSm,
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Manage Spaces',
                                style: LeafiaTypography.headlineMd,
                              ),
                              SizedBox(height: LeafiaSpacing.gutterXs),
                              Text(
                                'Drag to reorder rooms, verandas, and windowsills.',
                                style: LeafiaTypography.bodySm,
                              ),
                            ],
                          ),
                        ),
                        if (!_showForm)
                          TactileButton(
                            label: 'Add Space',
                            icon: Icons.add_rounded,
                            compact: true,
                            backgroundColor: context.leafia.forestGreen,
                            foregroundColor: context.leafia.onForestGreen,
                            lipColor: context.leafia.forestGreenLip,
                            onPressed: _openCreateForm,
                          ),
                      ],
                    ),
                  ),
                  if (_showForm)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        LeafiaSpacing.pageMargin,
                        LeafiaSpacing.gutterXs,
                        LeafiaSpacing.pageMargin,
                        LeafiaSpacing.gutterMd,
                      ),
                      child: _SpaceEditorCard(
                        formKey: _formKey,
                        nameController: _nameController,
                        airflowController: _airflowController,
                        selectedLight: _selectedLight,
                        isEditing: _editingSpace != null,
                        isSaving: _isSaving,
                        onLightChanged: (value) {
                          setState(() => _selectedLight = value);
                        },
                        onCancel: _closeForm,
                        onSubmit: () => _saveSpace(spaces),
                      ),
                    ),
                  Expanded(
                    child: spacesAsync.isLoading && !spacesAsync.hasValue
                        ? Center(
                            child: CircularProgressIndicator(
                              color: context.leafia.forestGreen,
                            ),
                          )
                        : spaces.isEmpty
                        ? _EmptySpacesNotice(onAddSpace: _openCreateForm)
                        : ReorderableListView.builder(
                            padding: const EdgeInsets.fromLTRB(
                              LeafiaSpacing.pageMargin,
                              LeafiaSpacing.gutterXs,
                              LeafiaSpacing.pageMargin,
                              LeafiaSpacing.section,
                            ),
                            buildDefaultDragHandles: false,
                            itemCount: spaces.length,
                            onReorderItem: (oldIndex, newIndex) =>
                                _handleReorder(spaces, oldIndex, newIndex),
                            proxyDecorator: (child, index, animation) {
                              return Material(
                                color: Colors.transparent,
                                elevation: 4,
                                borderRadius: LeafiaRadii.borderLg,
                                child: child,
                              );
                            },
                            itemBuilder: (context, index) {
                              final item = spaces[index];
                              return Padding(
                                key: ValueKey('space-row-${item.space.id}'),
                                padding: const EdgeInsets.only(
                                  bottom: LeafiaSpacing.gutterSm,
                                ),
                                child: _SpaceManagerTile(
                                  index: index,
                                  item: item,
                                  onEdit: () => _openEditForm(item.space),
                                  onDelete: () => _deleteSpace(item),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpaceEditorCard extends StatelessWidget {
  const _SpaceEditorCard({
    required this.formKey,
    required this.nameController,
    required this.airflowController,
    required this.selectedLight,
    required this.isEditing,
    required this.isSaving,
    required this.onLightChanged,
    required this.onCancel,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController airflowController;
  final LightLevel selectedLight;
  final bool isEditing;
  final bool isSaving;
  final ValueChanged<LightLevel> onLightChanged;
  final VoidCallback onCancel;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: context.leafia.sageBorder),
        boxShadow: context.leafia.cardShadow,
      ),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isEditing ? 'Edit Space' : 'New Space',
              style: LeafiaTypography.titleMd,
            ),
            const SizedBox(height: LeafiaSpacing.gutterMd),
            TextFormField(
              key: const ValueKey('space-name-field'),
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Space Name',
                hintText: 'e.g. Shaded Veranda',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a space name';
                }
                return null;
              },
            ),
            const SizedBox(height: LeafiaSpacing.gutterMd),
            const Text('Light Level', style: LeafiaTypography.labelSm),
            const SizedBox(height: LeafiaSpacing.gutterSm),
            Wrap(
              spacing: LeafiaSpacing.gutterSm,
              runSpacing: LeafiaSpacing.gutterSm,
              children: [
                for (final level in LightLevel.values)
                  ChoiceChip(
                    label: Text(level.displayName),
                    selected: selectedLight == level,
                    selectedColor: context.leafia.sageTint,
                    backgroundColor: context.leafia.surfaceSubtle,
                    side: BorderSide(
                      color: selectedLight == level
                          ? context.leafia.forestGreen
                          : context.leafia.outlineSubtle,
                    ),
                    labelStyle: LeafiaTypography.labelSm.copyWith(
                      color: selectedLight == level
                          ? context.leafia.onSageTint
                          : context.leafia.onSurfaceSubtle,
                    ),
                    onSelected: (_) => onLightChanged(level),
                  ),
              ],
            ),
            const SizedBox(height: LeafiaSpacing.gutterMd),
            TextFormField(
              key: const ValueKey('space-airflow-field'),
              controller: airflowController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Airflow Note (optional)',
                hintText: 'e.g. High Airflow, AC Room, Humid Corner',
              ),
            ),
            const SizedBox(height: LeafiaSpacing.gutterLg),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TactileButton.subtle(
                  label: 'Cancel',
                  compact: true,
                  onPressed: isSaving ? null : onCancel,
                ),
                const SizedBox(width: LeafiaSpacing.gutterSm),
                TactileButton(
                  label: isEditing ? 'Save Space' : 'Create Space',
                  compact: true,
                  backgroundColor: context.leafia.forestGreen,
                  foregroundColor: context.leafia.onForestGreen,
                  lipColor: context.leafia.forestGreenLip,
                  onPressed: isSaving ? null : onSubmit,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SpaceManagerTile extends StatelessWidget {
  const _SpaceManagerTile({
    required this.index,
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final int index;
  final SpaceWithPlantCount item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final space = item.space;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterMd,
        vertical: LeafiaSpacing.gutterMd,
      ),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderLg,
        border: Border.all(color: context.leafia.outlineSubtle),
        boxShadow: context.leafia.cardShadow,
      ),
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: index,
            child: Padding(
              padding: const EdgeInsets.only(right: LeafiaSpacing.gutterSm),
              child: Icon(
                Icons.drag_indicator_rounded,
                key: ValueKey('space-drag-${space.id}'),
                color: context.leafia.textMuted,
              ),
            ),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: context.leafia.sageTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              iconForSpace(space.name, space.lightLevel),
              size: 18,
              color: context.leafia.forestGreen,
            ),
          ),
          const SizedBox(width: LeafiaSpacing.gutterMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  space.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LeafiaTypography.titleMd,
                ),
                const SizedBox(height: LeafiaSpacing.gutterXs),
                Text(
                  formatSpaceSummaryLine(item),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: LeafiaTypography.tabular(LeafiaTypography.bodySm),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit ${space.name}',
            onPressed: onEdit,
            icon: Icon(
              Icons.edit_outlined,
              size: 20,
              color: context.leafia.forestGreen,
            ),
          ),
          IconButton(
            tooltip: 'Delete ${space.name}',
            onPressed: onDelete,
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 20,
              color: context.leafia.terracottaDeep,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySpacesNotice extends StatelessWidget {
  const _EmptySpacesNotice({required this.onAddSpace});

  final VoidCallback onAddSpace;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.home_outlined,
              size: 40,
              color: context.leafia.forestGreen,
            ),
            const SizedBox(height: LeafiaSpacing.gutterMd),
            const Text(
              'No microclimate spaces yet',
              style: LeafiaTypography.titleMd,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: LeafiaSpacing.gutterXs),
            const Text(
              'Add your veranda, windowsill, or indoor rooms to group plants by light and airflow.',
              style: LeafiaTypography.bodySm,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: LeafiaSpacing.gutterLg),
            TactileButton(
              label: 'Add First Space',
              icon: Icons.add_rounded,
              backgroundColor: context.leafia.forestGreen,
              foregroundColor: context.leafia.onForestGreen,
              lipColor: context.leafia.forestGreenLip,
              onPressed: onAddSpace,
            ),
          ],
        ),
      ),
    );
  }
}
