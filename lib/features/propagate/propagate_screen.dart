import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:material_ui/material_ui.dart';

class PropagateScreen extends ConsumerWidget {
  const PropagateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cuttingsAsync = ref.watch(propagationsStreamProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(LeafiaSpacing.pageMargin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Propagation Station',
              style: LeafiaTypography.headlineLgMobile,
            ),
            const SizedBox(height: LeafiaSpacing.gutterSm),
            cuttingsAsync.when(
              data: (cuttings) => Text(
                '${cuttings.length} active cuttings',
                style: LeafiaTypography.tabular(LeafiaTypography.bodyMd),
              ),
              loading: () => const Text(
                'Loading cuttings...',
                style: LeafiaTypography.bodyMd,
              ),
              error: (error, _) => Text(
                'Unable to load cuttings: $error',
                style: LeafiaTypography.bodyMd,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
