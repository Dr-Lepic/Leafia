import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:material_ui/material_ui.dart';

class MyPlantsScreen extends ConsumerWidget {
  const MyPlantsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plantsAsync = ref.watch(plantsStreamProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(LeafiaSpacing.pageMargin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'My Plants',
                  style: LeafiaTypography.headlineLgMobile,
                ),
                const SizedBox(width: LeafiaSpacing.gutterSm),
                plantsAsync.when(
                  data: (plants) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: LeafiaSpacing.gutterSm,
                      vertical: LeafiaSpacing.gutterXs,
                    ),
                    decoration: BoxDecoration(
                      color: LeafiaColors.sageTint,
                      borderRadius: LeafiaRadii.borderFull,
                    ),
                    child: Text(
                      '${plants.length} Potted',
                      style: LeafiaTypography.tabular(
                        LeafiaTypography.labelSm,
                      ).copyWith(color: LeafiaColors.onSageTint),
                    ),
                  ),
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
              ],
            ),
            const SizedBox(height: LeafiaSpacing.gutterMd),
            const Text(
              'Plant collection & microclimates ready in Milestone 3.',
              style: LeafiaTypography.bodyMd,
            ),
          ],
        ),
      ),
    );
  }
}
