import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/botanical_empty_medallion.dart';
import 'package:leafia/core/widgets/leafia_circle_icon_button.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/daos/recipes_dao.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/features/recipes/widgets/feeding_log_card.dart';
import 'package:leafia/features/recipes/widgets/fertilizer_card.dart';
import 'package:leafia/features/recipes/widgets/fertilizer_editor_sheet.dart';
import 'package:leafia/features/recipes/widgets/soil_mix_card.dart';
import 'package:leafia/features/recipes/widgets/soil_mix_editor_sheet.dart';
import 'package:leafia/features/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

class RecipesScreen extends ConsumerWidget {
  const RecipesScreen({super.key});

  void _openSettings(BuildContext context) {
    HapticFeedback.selectionClick();
    if (GoRouter.maybeOf(context) != null) {
      context.push('/settings');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const SettingsScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedTab = ref.watch(recipesTabProvider);
    final mixesAsync = ref.watch(soilMixesStreamProvider);
    final fertilizersAsync = ref.watch(fertilizerSummariesStreamProvider);
    final feedingLogsAsync = ref.watch(recentFeedingLogsStreamProvider);
    final now = ref.watch(todayClockProvider)();

    final palette = context.leafia;
    final feedingLogs =
        feedingLogsAsync.asData?.value ?? const <FeedingLogEntry>[];

    return ColoredBox(
      color: palette.canvas,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: LeafiaSpacing.maxContentWidth,
            ),
            child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterLg,
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterMd,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _RecipesHeader(
                      onSettingsTap: () => _openSettings(context),
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    _RecipesSegmentedToggle(
                      selected: selectedTab,
                      onChanged: (tab) {
                        HapticFeedback.selectionClick();
                        ref.read(recipesTabProvider.notifier).select(tab);
                      },
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterLg),
                    AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : LeafiaMotion.stateCrossfadeDuration,
                      child: selectedTab == RecipesTab.soilMixes
                          ? TactileButton(
                              key: const ValueKey('new-soil-recipe-button'),
                              label: 'New Soil Recipe',
                              icon: Icons.add_rounded,
                              backgroundColor: palette.forestGreen,
                              foregroundColor: palette.onForestGreen,
                              lipColor: palette.forestGreenLip,
                              expand: true,
                              onPressed: () => showSoilMixEditorSheet(context),
                            )
                          : TactileButton(
                              key: const ValueKey('new-fertilizer-button'),
                              label: 'New Fertilizer',
                              icon: Icons.add_rounded,
                              backgroundColor: palette.forestGreen,
                              foregroundColor: palette.onForestGreen,
                              lipColor: palette.forestGreenLip,
                              expand: true,
                              onPressed: () =>
                                  showFertilizerEditorSheet(context),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            if (selectedTab == RecipesTab.soilMixes)
              ..._buildSoilMixesSlivers(
                context: context,
                ref: ref,
                mixesAsync: mixesAsync,
                feedingLogs: feedingLogs,
                now: now,
              )
            else
              ..._buildFertilizersSlivers(
                context: context,
                ref: ref,
                fertilizersAsync: fertilizersAsync,
                feedingLogs: feedingLogs,
                now: now,
              ),
          ],
        ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildSoilMixesSlivers({
    required BuildContext context,
    required WidgetRef ref,
    required AsyncValue<List<SoilMixWithIngredients>> mixesAsync,
    required List<FeedingLogEntry> feedingLogs,
    required DateTime now,
  }) {
    final palette = context.leafia;
    return [
      if (mixesAsync.isLoading && !mixesAsync.hasValue)
        SliverPadding(
          padding: const EdgeInsets.symmetric(vertical: LeafiaSpacing.section),
          sliver: SliverToBoxAdapter(
            child: Center(
              child: CircularProgressIndicator(
                color: palette.forestGreen,
              ),
            ),
          ),
        )
      else if (mixesAsync.hasError && !mixesAsync.hasValue)
        SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: LeafiaSpacing.pageMargin,
          ),
          sliver: SliverToBoxAdapter(
            child: _ErrorStateCard(
              message: 'Could not load soil mixes right now. Please try again.',
              onRetry: () => ref.invalidate(soilMixesStreamProvider),
            ),
          ),
        )
      else ...[
        if ((mixesAsync.asData?.value ?? const []).isEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.pageMargin,
            ),
            sliver: SliverToBoxAdapter(
              child: _EmptyRecipesCard(
                icon: Icons.layers_outlined,
                title: 'No soil mixes saved yet',
                subtitle:
                    'Craft a custom potting blend with exact 100% ingredient ratios to assign across your plants.',
                actionLabel: 'Create First Mix',
                onAction: () => showSoilMixEditorSheet(context),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.pageMargin,
            ),
            sliver: SliverList.separated(
              itemCount: mixesAsync.asData!.value.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: LeafiaSpacing.gutterMd),
              itemBuilder: (context, index) {
                final item = mixesAsync.asData!.value[index];
                return SoilMixCard(
                  key: ValueKey('soil-mix-card-${item.mix.id}'),
                  item: item,
                  onEdit: () => showSoilMixEditorSheet(
                    context,
                    existingMix: item,
                  ),
                );
              },
            ),
          ),
      ],
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          LeafiaSpacing.pageMargin,
          LeafiaSpacing.gutterLg,
          LeafiaSpacing.pageMargin,
          LeafiaSpacing.section,
        ),
        sliver: SliverToBoxAdapter(
          child: FeedingLogCard(
            key: const ValueKey('soil-mixes-feeding-preview'),
            entries: feedingLogs,
            now: now,
            compact: true,
            onViewAll: () {
              HapticFeedback.selectionClick();
              ref
                  .read(recipesTabProvider.notifier)
                  .select(RecipesTab.fertilizers);
            },
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildFertilizersSlivers({
    required BuildContext context,
    required WidgetRef ref,
    required AsyncValue<List<FertilizerSummary>> fertilizersAsync,
    required List<FeedingLogEntry> feedingLogs,
    required DateTime now,
  }) {
    final palette = context.leafia;
    return [
      if (fertilizersAsync.isLoading && !fertilizersAsync.hasValue)
        SliverPadding(
          padding: const EdgeInsets.symmetric(vertical: LeafiaSpacing.section),
          sliver: SliverToBoxAdapter(
            child: Center(
              child: CircularProgressIndicator(
                color: palette.forestGreen,
              ),
            ),
          ),
        )
      else if (fertilizersAsync.hasError && !fertilizersAsync.hasValue)
        SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: LeafiaSpacing.pageMargin,
          ),
          sliver: SliverToBoxAdapter(
            child: _ErrorStateCard(
              message:
                  'Could not load fertilizers right now. Please try again.',
              onRetry: () => ref.invalidate(fertilizerSummariesStreamProvider),
            ),
          ),
        )
      else ...[
        if ((fertilizersAsync.asData?.value ?? const []).isEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.pageMargin,
            ),
            sliver: SliverToBoxAdapter(
              child: _EmptyRecipesCard(
                icon: Icons.science_outlined,
                title: 'No fertilizers saved yet',
                subtitle:
                    'Add your liquid feeds, granules, or organic boosters with NPK ratios and default dilutions.',
                actionLabel: 'Add First Fertilizer',
                onAction: () => showFertilizerEditorSheet(context),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.pageMargin,
            ),
            sliver: SliverList.separated(
              itemCount: fertilizersAsync.asData!.value.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: LeafiaSpacing.gutterMd),
              itemBuilder: (context, index) {
                final summary = fertilizersAsync.asData!.value[index];
                return FertilizerCard(
                  key: ValueKey('fertilizer-card-${summary.fertilizer.id}'),
                  summary: summary,
                  now: now,
                  onEdit: () => showFertilizerEditorSheet(
                    context,
                    existingFertilizer: summary.fertilizer,
                  ),
                );
              },
            ),
          ),
      ],
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          LeafiaSpacing.pageMargin,
          LeafiaSpacing.gutterLg,
          LeafiaSpacing.pageMargin,
          LeafiaSpacing.section,
        ),
        sliver: SliverToBoxAdapter(
          child: FeedingLogCard(
            key: const ValueKey('fertilizers-feeding-log'),
            entries: feedingLogs,
            now: now,
            compact: false,
          ),
        ),
      ),
    ];
  }
}

class _RecipesHeader extends StatelessWidget {
  const _RecipesHeader({required this.onSettingsTap});

  final VoidCallback onSettingsTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Row(
      children: [
        Expanded(
          child: Text(
            'Mixes & Nutrition',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LeafiaTypography.headlineLgMobile.copyWith(
              color: palette.onCanvas,
            ),
          ),
        ),
        const SizedBox(width: LeafiaSpacing.gutterSm),
        LeafiaCircleIconButton(
          key: const ValueKey('recipes-settings-button'),
          label: 'Settings',
          icon: Icons.settings_outlined,
          onTap: onSettingsTap,
        ),
      ],
    );
  }
}

class _RecipesSegmentedToggle extends StatelessWidget {
  const _RecipesSegmentedToggle({
    required this.selected,
    required this.onChanged,
  });

  final RecipesTab selected;
  final ValueChanged<RecipesTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXs),
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: LeafiaRadii.borderFull,
        border: Border.all(color: palette.outlineSubtle),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentOption(
              key: const ValueKey('recipes-tab-soil-mixes'),
              label: 'Soil Mixes',
              icon: Icons.layers_outlined,
              isSelected: selected == RecipesTab.soilMixes,
              disableAnimations: disableAnimations,
              onTap: () => onChanged(RecipesTab.soilMixes),
            ),
          ),
          const SizedBox(width: LeafiaSpacing.gutterXs),
          Expanded(
            child: _SegmentOption(
              key: const ValueKey('recipes-tab-fertilizers'),
              label: 'Fertilizers',
              icon: Icons.science_outlined,
              isSelected: selected == RecipesTab.fertilizers,
              disableAnimations: disableAnimations,
              onTap: () => onChanged(RecipesTab.fertilizers),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentOption extends StatelessWidget {
  const _SegmentOption({
    super.key,
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.disableAnimations,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final bool disableAnimations;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: LeafiaRadii.borderFull,
          onTap: onTap,
          child: AnimatedContainer(
            duration: disableAnimations
                ? Duration.zero
                : LeafiaMotion.tapPressDuration,
            curve: LeafiaMotion.tapPressCurve,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.gutterMd,
              vertical: LeafiaSpacing.gutterSm,
            ),
            decoration: BoxDecoration(
              color: isSelected ? palette.surfaceCard : Colors.transparent,
              borderRadius: LeafiaRadii.borderFull,
              boxShadow: isSelected ? palette.pillShadow : const [],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: isSelected ? palette.forestGreen : palette.textMuted,
                ),
                const SizedBox(width: LeafiaSpacing.gutterXs),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LeafiaTypography.labelLg.copyWith(
                      color: isSelected
                          ? palette.forestGreen
                          : palette.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyRecipesCard extends StatelessWidget {
  const _EmptyRecipesCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: palette.outlineSubtle),
        boxShadow: palette.cardShadow,
      ),
      child: Column(
        children: [
          BotanicalEmptyMedallion(
            icon: icon,
            motif: BotanicalMedallionMotif.apothecary,
            size: 68,
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          Text(
            title,
            style: LeafiaTypography.headlineMd.copyWith(
              color: palette.onSurfaceCard,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: LeafiaSpacing.gutterXs),
          ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: LeafiaSpacing.maxEmptyProseWidth,
            ),
            child: Text(
              subtitle,
              style: LeafiaTypography.bodyMd.copyWith(color: palette.textMuted),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterLg),
          TactileButton(
            label: actionLabel,
            icon: Icons.add_rounded,
            backgroundColor: palette.sageTint,
            foregroundColor: palette.onSageTint,
            borderColor: palette.sageBorder,
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}

class _ErrorStateCard extends StatelessWidget {
  const _ErrorStateCard({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: palette.terracottaTint,
        borderRadius: LeafiaRadii.borderLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: LeafiaTypography.bodyMd.copyWith(
              color: palette.onTerracottaTint,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: LeafiaSpacing.gutterSm),
            TactileButton.subtle(
              label: 'Retry',
              icon: Icons.refresh_rounded,
              compact: true,
              onPressed: onRetry,
            ),
          ],
        ],
      ),
    );
  }
}
