import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/data/providers/settings_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Settings card for selecting Leafia's Light / Dark Botanical theme mode and
/// seasonal watering care rhythm (Summer, Spring–Fall, Monsoon–Winter).
class AppearanceAndRhythmSection extends ConsumerWidget {
  const AppearanceAndRhythmSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final themeMode =
        ref.watch(themeModeProvider).asData?.value ?? ThemeMode.system;
    final seasonalRhythm =
        ref.watch(seasonalRhythmProvider).asData?.value ??
        SeasonalRhythm.springFall;

    final cardColor = isDark
        ? LeafiaDarkColors.surfaceCard
        : LeafiaColors.surfaceCard;
    final subtleColor = isDark
        ? LeafiaDarkColors.surfaceSubtle
        : LeafiaColors.surfaceSubtle;
    final outlineColor = isDark
        ? LeafiaDarkColors.outlineSubtle
        : LeafiaColors.outlineSubtle;
    final iconBg = isDark ? LeafiaDarkColors.sageTint : LeafiaColors.sageTint;
    final iconFg = isDark
        ? LeafiaDarkColors.forestGreen
        : LeafiaColors.forestGreen;
    final titleColor = isDark
        ? LeafiaDarkColors.onSurfaceCard
        : LeafiaColors.onSurfaceCard;
    final mutedColor = isDark
        ? LeafiaDarkColors.textMuted
        : LeafiaColors.textMuted;

    return Container(
      key: const ValueKey('settings-appearance-rhythm-section'),
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: outlineColor),
        boxShadow: isDark ? const <BoxShadow>[] : LeafiaShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isDark
                      ? Icons.dark_mode_outlined
                      : Icons.palette_outlined,
                  size: 20,
                  color: iconFg,
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Appearance & Seasonal Rhythm',
                      style: LeafiaTypography.titleMd.copyWith(
                        color: titleColor,
                      ),
                    ),
                    Text(
                      'Dark Botanical theme & seasonal watering guidance',
                      style: LeafiaTypography.bodySm.copyWith(
                        color: mutedColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterLg),
          Text(
            'Appearance',
            style: LeafiaTypography.labelLg.copyWith(color: titleColor),
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Row(
            children: [
              Expanded(
                child: _ChoicePill(
                  key: const ValueKey('theme-mode-system'),
                  label: 'System',
                  icon: Icons.brightness_auto_outlined,
                  selected: themeMode == ThemeMode.system,
                  isDark: isDark,
                  disableAnimations: disableAnimations,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    ref
                        .read(themeModeProvider.notifier)
                        .setThemeMode(ThemeMode.system);
                  },
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: _ChoicePill(
                  key: const ValueKey('theme-mode-light'),
                  label: 'Light',
                  icon: Icons.light_mode_outlined,
                  selected: themeMode == ThemeMode.light,
                  isDark: isDark,
                  disableAnimations: disableAnimations,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    ref
                        .read(themeModeProvider.notifier)
                        .setThemeMode(ThemeMode.light);
                  },
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: _ChoicePill(
                  key: const ValueKey('theme-mode-dark'),
                  label: 'Dark',
                  icon: Icons.dark_mode_outlined,
                  selected: themeMode == ThemeMode.dark,
                  isDark: isDark,
                  disableAnimations: disableAnimations,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    ref
                        .read(themeModeProvider.notifier)
                        .setThemeMode(ThemeMode.dark);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterLg),
          Divider(height: 1, color: outlineColor),
          const SizedBox(height: LeafiaSpacing.gutterLg),
          Text(
            'Seasonal Care Rhythm',
            style: LeafiaTypography.labelLg.copyWith(color: titleColor),
          ),
          const SizedBox(height: LeafiaSpacing.gutterXs),
          Text(
            'Tunes adaptive watering suggestions for local temperature and humidity.',
            style: LeafiaTypography.bodySm.copyWith(color: mutedColor),
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterSm,
            children: [
              _SeasonChip(
                key: const ValueKey('season-summer'),
                label: 'Summer',
                icon: Icons.wb_sunny_outlined,
                selected: seasonalRhythm == SeasonalRhythm.summer,
                isDark: isDark,
                disableAnimations: disableAnimations,
                onTap: () {
                  HapticFeedback.selectionClick();
                  ref
                      .read(seasonalRhythmProvider.notifier)
                      .setSeasonalRhythm(SeasonalRhythm.summer);
                },
              ),
              _SeasonChip(
                key: const ValueKey('season-springFall'),
                label: 'Spring–Fall',
                icon: Icons.eco_outlined,
                selected: seasonalRhythm == SeasonalRhythm.springFall,
                isDark: isDark,
                disableAnimations: disableAnimations,
                onTap: () {
                  HapticFeedback.selectionClick();
                  ref
                      .read(seasonalRhythmProvider.notifier)
                      .setSeasonalRhythm(SeasonalRhythm.springFall);
                },
              ),
              _SeasonChip(
                key: const ValueKey('season-monsoonWinter'),
                label: 'Monsoon–Winter',
                icon: Icons.water_drop_outlined,
                selected: seasonalRhythm == SeasonalRhythm.monsoonWinter,
                isDark: isDark,
                disableAnimations: disableAnimations,
                onTap: () {
                  HapticFeedback.selectionClick();
                  ref
                      .read(seasonalRhythmProvider.notifier)
                      .setSeasonalRhythm(SeasonalRhythm.monsoonWinter);
                },
              ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          Container(
            key: const ValueKey('seasonal-rhythm-guidance'),
            width: double.infinity,
            padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
            decoration: BoxDecoration(
              color: subtleColor,
              borderRadius: LeafiaRadii.borderMd,
              border: Border.all(color: outlineColor),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.schedule_rounded, size: 18, color: iconFg),
                const SizedBox(width: LeafiaSpacing.gutterSm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        seasonalRhythm.displayName,
                        style: LeafiaTypography.labelSm.copyWith(
                          color: titleColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        seasonalRhythm.subtitle,
                        style: LeafiaTypography.bodySm.copyWith(
                          color: mutedColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.isDark,
    required this.disableAnimations,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool isDark;
  final bool disableAnimations;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (isDark ? LeafiaDarkColors.forestGreen : LeafiaColors.forestGreen)
        : (isDark ? LeafiaDarkColors.surfaceSubtle : LeafiaColors.surfaceSubtle);
    final fg = selected
        ? (isDark ? LeafiaDarkColors.onForestGreen : LeafiaColors.onForestGreen)
        : (isDark
              ? LeafiaDarkColors.onSurfaceSubtle
              : LeafiaColors.onSurfaceSubtle);
    final border = selected
        ? (isDark ? LeafiaDarkColors.forestGreen : LeafiaColors.forestGreen)
        : (isDark ? LeafiaDarkColors.outlineSubtle : LeafiaColors.outlineSubtle);

    return Semantics(
      button: true,
      selected: selected,
      label: '$label theme mode',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: LeafiaRadii.borderFull,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: AnimatedContainer(
              duration: disableAnimations
                  ? Duration.zero
                  : LeafiaMotion.tapPressDuration,
              curve: LeafiaMotion.tapPressCurve,
              padding: const EdgeInsets.symmetric(
                horizontal: LeafiaSpacing.gutterSm,
                vertical: LeafiaSpacing.gutterSm,
              ),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: LeafiaRadii.borderFull,
                border: Border.all(color: border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LeafiaTypography.labelSm.copyWith(
                        color: fg,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      ),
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

class _SeasonChip extends StatelessWidget {
  const _SeasonChip({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.isDark,
    required this.disableAnimations,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool isDark;
  final bool disableAnimations;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (isDark ? LeafiaDarkColors.sageTint : LeafiaColors.sageTint)
        : (isDark ? LeafiaDarkColors.surfaceSubtle : LeafiaColors.surfaceSubtle);
    final fg = selected
        ? (isDark ? LeafiaDarkColors.onSageTint : LeafiaColors.onSageTint)
        : (isDark
              ? LeafiaDarkColors.onSurfaceSubtle
              : LeafiaColors.onSurfaceSubtle);
    final border = selected
        ? (isDark ? LeafiaDarkColors.forestGreen : LeafiaColors.forestGreen)
        : (isDark ? LeafiaDarkColors.outlineSubtle : LeafiaColors.outlineSubtle);

    return Semantics(
      button: true,
      selected: selected,
      label: '$label seasonal care rhythm',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: LeafiaRadii.borderFull,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: AnimatedContainer(
              duration: disableAnimations
                  ? Duration.zero
                  : LeafiaMotion.tapPressDuration,
              curve: LeafiaMotion.tapPressCurve,
              padding: const EdgeInsets.symmetric(
                horizontal: LeafiaSpacing.gutterMd,
                vertical: LeafiaSpacing.gutterSm,
              ),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: LeafiaRadii.borderFull,
                border: Border.all(color: border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: LeafiaTypography.labelSm.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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
