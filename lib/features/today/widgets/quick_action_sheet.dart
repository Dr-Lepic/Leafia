import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:material_ui/material_ui.dart';

/// Quick action bottom sheet opened from the Today Dashboard `+` button.
class QuickActionSheet extends ConsumerWidget {
  const QuickActionSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plants = ref.watch(plantsStreamProvider).asData?.value ?? const [];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          LeafiaSpacing.pageMargin,
          LeafiaSpacing.gutterSm,
          LeafiaSpacing.pageMargin,
          LeafiaSpacing.section,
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
              subtitle: 'Open My Plants collection',
              onTap: () {
                Navigator.of(context).pop();
                context.go('/plants');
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
                subtitle: 'Quickly log care for ${plants.first.nickname}',
                onTap: () async {
                  final now = ref.read(todayClockProvider)();
                  await ref.read(careDaoProvider).logAdHocCare(
                        plantId: plants.first.id,
                        taskType: CareTaskType.water,
                        now: now,
                        notes: 'Ad-hoc watering',
                      );
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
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
          ],
        ),
      ),
    );
  }
}

class _QuickSheetTile extends StatelessWidget {
  const _QuickSheetTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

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
              const Icon(
                Icons.chevron_right_rounded,
                color: LeafiaColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
