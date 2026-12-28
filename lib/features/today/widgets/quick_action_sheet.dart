import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/features/plants/widgets/add_edit_plant_sheet.dart';
import 'package:leafia/features/propagate/widgets/add_edit_cutting_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Quick action bottom sheet opened from the Today Dashboard `+` button.
///
/// Focused on 4 core quick-capture actions to stay within working-memory limits.
class QuickActionSheet extends ConsumerStatefulWidget {
  const QuickActionSheet({super.key});

  @override
  ConsumerState<QuickActionSheet> createState() => _QuickActionSheetState();
}

class _QuickActionSheetState extends ConsumerState<QuickActionSheet> {
  bool _showAdHocPicker = false;
  int? _selectedPlantId;
  CareTaskType _selectedTaskType = CareTaskType.water;
  bool _loggingAdHoc = false;

  Future<void> _submitAdHocCare(List<Plant> plants) async {
    if (_loggingAdHoc || plants.isEmpty) return;
    final selectedPlant = plants.firstWhere(
      (p) => p.id == _selectedPlantId,
      orElse: () => plants.first,
    );

    setState(() => _loggingAdHoc = true);
    try {
      final now = ref.read(todayClockProvider)();
      final careDao = ref.read(careDaoProvider);
      final logId = await careDao.logAdHocCare(
        plantId: selectedPlant.id,
        taskType: _selectedTaskType,
        now: now,
        notes: 'Ad-hoc ${_selectedTaskType.displayName.toLowerCase()}',
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Logged ${_selectedTaskType.displayName} for ${selectedPlant.nickname}',
            ),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () {
                careDao.undoCompletedLogById(logId, now: now);
              },
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _loggingAdHoc = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final plants = ref.watch(plantsStreamProvider).asData?.value ?? const [];
    final activePlantId =
        _selectedPlantId != null && plants.any((p) => p.id == _selectedPlantId)
            ? _selectedPlantId
            : (plants.isNotEmpty ? plants.first.id : null);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          LeafiaSpacing.pageMargin,
          LeafiaSpacing.gutterSm,
          LeafiaSpacing.pageMargin,
          LeafiaSpacing.section + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.outlineSubtle,
                  borderRadius: LeafiaRadii.borderFull,
                ),
              ),
            ),
            const SizedBox(height: LeafiaSpacing.gutterLg),
            Text(
              'Quick Actions',
              style: LeafiaTypography.headlineMd.copyWith(
                color: palette.onSurfaceCard,
              ),
            ),
            const SizedBox(height: LeafiaSpacing.gutterMd),
            _QuickSheetTile(
              icon: Icons.local_florist_rounded,
              iconBg: palette.sageTint,
              iconColor: palette.forestGreen,
              title: 'Add Plant',
              subtitle: 'Add a new houseplant to your collection',
              onTap: () {
                final hostContext = Navigator.of(context).context;
                Navigator.of(context).pop();
                showAddEditPlantSheet(hostContext);
              },
            ),
            const SizedBox(height: LeafiaSpacing.gutterSm),
            _QuickSheetTile(
              icon: Icons.content_cut_rounded,
              iconBg: palette.waterTint,
              iconColor: palette.onWaterTint,
              title: 'Add Cutting',
              subtitle: 'Track a new propagation cutting right away',
              onTap: () {
                final hostContext = Navigator.of(context).context;
                Navigator.of(context).pop();
                showAddEditCuttingSheet(hostContext);
              },
            ),
            if (plants.isNotEmpty) ...[
              const SizedBox(height: LeafiaSpacing.gutterSm),
              _QuickSheetTile(
                icon: Icons.water_drop_rounded,
                iconBg: palette.terracottaTint,
                iconColor: palette.onTerracottaTint,
                title: 'Log Ad-hoc Care',
                subtitle: 'Choose a plant and care task to log',
                trailingIcon: _showAdHocPicker
                    ? Icons.expand_less_rounded
                    : Icons.chevron_right_rounded,
                onTap: () {
                  setState(() {
                    _showAdHocPicker = !_showAdHocPicker;
                    _selectedPlantId ??= plants.first.id;
                  });
                },
              ),
              if (_showAdHocPicker && activePlantId != null) ...[
                const SizedBox(height: LeafiaSpacing.gutterSm),
                Container(
                  key: const ValueKey('adhoc-care-picker'),
                  padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
                  decoration: BoxDecoration(
                    color: palette.surfaceCard,
                    borderRadius: LeafiaRadii.borderLg,
                    border: Border.all(color: palette.sageBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Plant',
                        style: LeafiaTypography.labelSm.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                      const SizedBox(height: LeafiaSpacing.gutterXs),
                      DropdownButtonFormField<int>(
                        key: const ValueKey('adhoc-plant-dropdown'),
                        initialValue: activePlantId,
                        dropdownColor: palette.surfaceCard,
                        items: plants
                            .map(
                              (plant) => DropdownMenuItem<int>(
                                value: plant.id,
                                child: Text(
                                  plant.nickname,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedPlantId = value);
                          }
                        },
                      ),
                      const SizedBox(height: LeafiaSpacing.gutterMd),
                      Text(
                        'Care Task',
                        style: LeafiaTypography.labelSm.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                      const SizedBox(height: LeafiaSpacing.gutterXs),
                      Wrap(
                        spacing: LeafiaSpacing.gutterSm,
                        runSpacing: LeafiaSpacing.gutterXs,
                        children: CareTaskType.values.map((type) {
                          final selected = type == _selectedTaskType;
                          return ChoiceChip(
                            label: Text(type.displayName),
                            selected: selected,
                            selectedColor: palette.sageTint,
                            backgroundColor: palette.surfaceSubtle,
                            side: BorderSide(
                              color: selected
                                  ? palette.forestGreen
                                  : palette.outlineSubtle,
                            ),
                            labelStyle: LeafiaTypography.labelSm.copyWith(
                              color: selected
                                  ? palette.onSageTint
                                  : palette.onSurfaceSubtle,
                            ),
                            showCheckmark: false,
                            onSelected: (_) {
                              setState(() => _selectedTaskType = type);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: LeafiaSpacing.gutterMd),
                      TactileButton(
                        key: const ValueKey('adhoc-care-submit'),
                        label: 'Log ${_selectedTaskType.displayName}',
                        icon: Icons.check_rounded,
                        backgroundColor: palette.forestGreen,
                        foregroundColor: palette.onForestGreen,
                        lipColor: palette.forestGreenLip,
                        expand: true,
                        onPressed:
                            _loggingAdHoc ? null : () => _submitAdHocCare(plants),
                      ),
                    ],
                  ),
                ),
              ],
            ] else ...[
              const SizedBox(height: LeafiaSpacing.gutterSm),
              _QuickSheetTile(
                icon: Icons.auto_awesome_rounded,
                iconBg: palette.sageTint,
                iconColor: palette.forestGreen,
                title: 'Load Sample Garden',
                subtitle: 'Add starter spaces, plants, and care tasks',
                onTap: () async {
                  final db = ref.read(appDatabaseProvider);
                  final now = ref.read(todayClockProvider)();
                  await DemoSeed.seedSampleData(db, now: now);
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
            ],
            const SizedBox(height: LeafiaSpacing.gutterSm),
            _QuickSheetTile(
              key: const ValueKey('quick-action-tools-hub'),
              icon: Icons.auto_fix_high_rounded,
              iconBg: palette.sageTint,
              iconColor: palette.forestGreen,
              title: 'Botanical Tools & Lens',
              subtitle: 'Identify, Plant Doctor, Light Meter & Encyclopedia',
              onTap: () {
                Navigator.of(context).pop();
                context.push('/tools');
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickSheetTile extends StatelessWidget {
  const _QuickSheetTile({
    super.key,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailingIcon = Icons.chevron_right_rounded,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final IconData trailingIcon;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Material(
      color: palette.surfaceCard,
      borderRadius: LeafiaRadii.borderLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: LeafiaRadii.borderLg,
        child: Container(
          padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
          decoration: BoxDecoration(
            borderRadius: LeafiaRadii.borderLg,
            border: Border.all(color: palette.outlineSubtle),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: LeafiaSpacing.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: LeafiaTypography.titleMd.copyWith(
                        color: palette.onSurfaceCard,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: LeafiaTypography.bodySm.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                trailingIcon,
                color: palette.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
