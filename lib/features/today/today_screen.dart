import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:material_ui/material_ui.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dueTasksAsync = ref.watch(dueSchedulesStreamProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(LeafiaSpacing.pageMargin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Good Morning', style: LeafiaTypography.headlineLgMobile),
            const SizedBox(height: LeafiaSpacing.gutterSm),
            dueTasksAsync.when(
              data: (tasks) => Text(
                '${tasks.length} tasks due today',
                style: LeafiaTypography.tabular(LeafiaTypography.bodyMd),
              ),
              loading: () => const Text(
                'Loading care queue...',
                style: LeafiaTypography.bodyMd,
              ),
              error: (error, _) => Text(
                'Unable to load care queue: $error',
                style: LeafiaTypography.bodyMd,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
