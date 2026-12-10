import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:material_ui/material_ui.dart';

class RecipesScreen extends ConsumerWidget {
  const RecipesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mixesAsync = ref.watch(soilMixesStreamProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(LeafiaSpacing.pageMargin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Mixes & Nutrition',
              style: LeafiaTypography.headlineLgMobile,
            ),
            const SizedBox(height: LeafiaSpacing.gutterSm),
            mixesAsync.when(
              data: (mixes) => Text(
                '${mixes.length} soil mixes saved',
                style: LeafiaTypography.tabular(LeafiaTypography.bodyMd),
              ),
              loading: () => const Text(
                'Loading mixes...',
                style: LeafiaTypography.bodyMd,
              ),
              error: (error, _) => Text(
                'Unable to load mixes: $error',
                style: LeafiaTypography.bodyMd,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
