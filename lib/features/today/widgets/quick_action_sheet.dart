import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/features/plants/widgets/add_edit_plant_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Quick action bottom sheet opened from the Today Dashboard `+` button.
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
              textColor: LeafiaColors.sageTint,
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
                  color: LeafiaColors.outlineSubtle,
                  borderRadius: LeafiaRadii.borderFull,
                ),
              ),
            ),
            const SizedBox(height: LeafiaSpacing.gutterLg),
            const Text('Quick Actions', style: LeafiaTypography.headlineMd),
            const SizedBox(height: LeafiaSpacing.gutterMd),
            _QuickSheetTile(
              icon: Icons.local_florist_rounded,
              iconBg: LeafiaColors.sageTint,
              iconColor: LeafiaColors.forestGreen,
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
              iconBg: LeafiaColors.waterTint,
              iconColor: LeafiaColors.onWaterTint,
              title: 'Add Cutting',
              subtitle: 'Track a new propagation cutting',
              onTap: () {
                Navigator.of(context).pop();
                context.go('/propagate');
              },
            ),
            if (plants.isNotEmpty) ...[
              const SizedBox(height: LeafiaSpacing.gutterSm),
              _QuickSheetTile(
                icon: Icons.water_drop_rounded,
                iconBg: LeafiaColors.terracottaTint,
                iconColor: LeafiaColors.onTerracottaTint,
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
                    color: LeafiaColors.surfaceCard,
                    borderRadius: LeafiaRadii.borderLg,
                    border: Border.all(color: LeafiaColors.sageBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Plant', style: LeafiaTypography.labelSm),
                      const SizedBox(height: LeafiaSpacing.gutterXs),
                      DropdownButtonFormField<int>(
                        key: const ValueKey('adhoc-plant-dropdown'),
                        initialValue: activePlantId,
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
                      const Text('Care Task', style: LeafiaTypography.labelSm),
                      const SizedBox(height: LeafiaSpacing.gutterXs),
                      Wrap(
                        spacing: LeafiaSpacing.gutterSm,
                        runSpacing: LeafiaSpacing.gutterXs,
                        children: CareTaskType.values.map((type) {
                          final selected = type == _selectedTaskType;
                          return ChoiceChip(
                            label: Text(type.displayName),
                            selected: selected,
                            selectedColor: LeafiaColors.sageTint,
                            backgroundColor: LeafiaColors.surfaceSubtle,
                            side: BorderSide(
                              color: selected
                                  ? LeafiaColors.forestGreen
                                  : LeafiaColors.outlineSubtle,
                            ),
                            labelStyle: LeafiaTypography.labelSm.copyWith(
                              color: selected
                                  ? LeafiaColors.onSageTint
                                  : LeafiaColors.onSurfaceSubtle,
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
                        backgroundColor: LeafiaColors.forestGreen,
                        foregroundColor: LeafiaColors.onForestGreen,
                        lipColor: LeafiaColors.forestGreenLip,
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
                iconBg: LeafiaColors.sageTint,
                iconColor: LeafiaColors.forestGreen,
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
              icon: Icons.center_focus_weak_rounded,
              iconBg: LeafiaColors.sageTint,
              iconColor: LeafiaColors.forestGreen,
              title: 'Identify Plant',
              subtitle: 'Scan a leaf photo or match visually offline',
              onTap: () {
                Navigator.of(context).pop();
                context.push('/tools/identify');
              },
            ),
            const SizedBox(height: LeafiaSpacing.gutterSm),
            _QuickSheetTile(
              key: const ValueKey('quick-action-sick-plant-doctor'),
              icon: Icons.healing_rounded,
              iconBg: LeafiaColors.terracottaTint,
              iconColor: LeafiaColors.terracottaDeep,
              title: 'Sick Plant Doctor',
              subtitle: 'Diagnose leaf issues, pests & start treatment',
              onTap: () {
                Navigator.of(context).pop();
                context.push('/tools/doctor');
              },
            ),
            const SizedBox(height: LeafiaSpacing.gutterSm),
            _QuickSheetTile(
              icon: Icons.wb_sunny_rounded,
              iconBg: LeafiaColors.terracottaTint,
              iconColor: LeafiaColors.terracottaDeep,
              title: 'Light Meter',
              subtitle: 'Measure window Lux & match thriving plants',
              onTap: () {
                Navigator.of(context).pop();
                context.push('/tools/light-meter');
              },
            ),
            const SizedBox(height: LeafiaSpacing.gutterSm),
            _QuickSheetTile(
              icon: Icons.auto_fix_high_rounded,
              iconBg: LeafiaColors.sageTint,
              iconColor: LeafiaColors.forestGreen,
              title: 'Botanical Tools Hub',
              subtitle: 'Light meter, encyclopedia & smart plant tools',
              onTap: () {
                Navigator.of(context).pop();
                context.push('/tools');
              },
            ),
            const SizedBox(height: LeafiaSpacing.gutterSm),
            _QuickSheetTile(
              icon: Icons.menu_book_rounded,
              iconBg: LeafiaColors.sageTint,
              iconColor: LeafiaColors.forestGreen,
              title: 'Plant Encyclopedia',
              subtitle: 'Explore species care, toxicity & side-by-side compare',
              onTap: () {
                Navigator.of(context).pop();
                context.push('/explore');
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
    return Material(
      color: LeafiaColors.surfaceCard,
      borderRadius: LeafiaRadii.borderLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: LeafiaRadii.borderLg,
        child: Container(
          padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
          decoration: BoxDecoration(
            borderRadius: LeafiaRadii.borderLg,
            border: Border.all(color: LeafiaColors.outlineSubtle),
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
                    Text(title, style: LeafiaTypography.titleMd),
                    Text(subtitle, style: LeafiaTypography.bodySm),
                  ],
                ),
              ),
              Icon(
                trailingIcon,
                color: LeafiaColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
