import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/constants/app_version.dart';
import 'package:leafia/features/settings/widgets/appearance_and_rhythm_section.dart';
import 'package:leafia/features/settings/widgets/backup_section.dart';
import 'package:leafia/features/settings/widgets/openrouter_settings_section.dart';
import 'package:leafia/features/settings/widgets/reminders_section.dart';
import 'package:leafia/features/settings/widgets/weather_location_section.dart';
import 'package:material_ui/material_ui.dart';

/// Top-level Settings & Backup screen (`/settings`) for daily care reminders,
/// Open-Meteo / offline daylight settings, and local ZIP backup/restore.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _handleBack(BuildContext context) {
    HapticFeedback.selectionClick();
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasColor = isDark
        ? LeafiaDarkColors.canvas
        : LeafiaColors.creamCanvas;
    final cardColor = isDark
        ? LeafiaDarkColors.surfaceCard
        : LeafiaColors.surfaceCard;
    final outlineColor = isDark
        ? LeafiaDarkColors.outlineSubtle
        : LeafiaColors.outlineSubtle;
    final accentColor = isDark
        ? LeafiaDarkColors.forestGreen
        : LeafiaColors.forestGreen;
    final headingColor = isDark
        ? LeafiaDarkColors.onCanvas
        : LeafiaColors.onCreamCanvas;

    return Scaffold(
      backgroundColor: canvasColor,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterMd,
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterMd,
              ),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: 'Back',
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: const ValueKey('settings-back-button'),
                          customBorder: const CircleBorder(),
                          onTap: () => _handleBack(context),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: cardColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: outlineColor),
                                  boxShadow: isDark
                                      ? const <BoxShadow>[]
                                      : LeafiaShadows.pill,
                                ),
                                child: Icon(
                                  Icons.arrow_back_rounded,
                                  size: 20,
                                  color: accentColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: LeafiaSpacing.gutterSm),
                    Expanded(
                      child: Text(
                        'Settings & Backup',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LeafiaTypography.headlineMd.copyWith(
                          color: headingColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterXs,
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.section,
              ),
              sliver: SliverList.list(
                children: const [
                  RemindersSection(),
                  SizedBox(height: LeafiaSpacing.gutterLg),
                  WeatherLocationSection(),
                  SizedBox(height: LeafiaSpacing.gutterLg),
                  OpenRouterSettingsSection(),
                  SizedBox(height: LeafiaSpacing.gutterLg),
                  AppearanceAndRhythmSection(),
                  SizedBox(height: LeafiaSpacing.gutterLg),
                  BackupSection(),
                  SizedBox(height: LeafiaSpacing.gutterLg),
                  _AboutOfflinePrivacyCard(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutOfflinePrivacyCard extends StatelessWidget {
  const _AboutOfflinePrivacyCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark
        ? LeafiaDarkColors.surfaceCard
        : LeafiaColors.surfaceCard;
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
    final bodyColor = isDark
        ? LeafiaDarkColors.textMuted
        : LeafiaColors.textMuted;

    return Container(
      key: const ValueKey('settings-about-section'),
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: outlineColor),
        boxShadow: isDark ? const <BoxShadow>[] : LeafiaShadows.card,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.eco_outlined,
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
                  'Leafia v${AppVersion.versionName} • 100% Local & Offline',
                  style: LeafiaTypography.titleMd.copyWith(color: titleColor),
                ),
                const SizedBox(height: LeafiaSpacing.gutterXs),
                Text(
                  'Zero accounts, zero cloud tracking. Your plants and photos stay on this device.',
                  style: LeafiaTypography.bodySm.copyWith(color: bodyColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
