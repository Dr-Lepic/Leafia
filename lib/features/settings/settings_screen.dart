import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/constants/app_version.dart';
import 'package:leafia/core/widgets/leafia_circle_icon_button.dart';
import 'package:leafia/features/settings/widgets/appearance_and_rhythm_section.dart';
import 'package:leafia/features/settings/widgets/app_updates_section.dart';
import 'package:leafia/features/settings/widgets/backup_section.dart';
import 'package:leafia/features/settings/widgets/demo_data_section.dart';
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
    final palette = context.leafia;

    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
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
                LeafiaSpacing.gutterMd,
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterMd,
              ),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    LeafiaCircleIconButton(
                      key: const ValueKey('settings-back-button'),
                      label: 'Back',
                      icon: Icons.arrow_back_rounded,
                      onTap: () => _handleBack(context),
                    ),
                    const SizedBox(width: LeafiaSpacing.gutterSm),
                    Expanded(
                      child: Text(
                        'Settings & Backup',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LeafiaTypography.headlineMd.copyWith(
                          color: palette.onCanvas,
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
                  AppUpdatesSection(),
                  SizedBox(height: LeafiaSpacing.gutterLg),
                  _AboutOfflinePrivacyCard(),
                  DemoDataSection(),
                ],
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

class _AboutOfflinePrivacyCard extends StatelessWidget {
  const _AboutOfflinePrivacyCard();

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;

    return Container(
      key: const ValueKey('settings-about-section'),
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: palette.outlineSubtle),
        boxShadow: palette.cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: palette.sageTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.eco_outlined,
              size: 20,
              color: palette.forestGreen,
            ),
          ),
          const SizedBox(width: LeafiaSpacing.gutterMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Leafia v${AppVersion.versionName} • 100% Local & Offline',
                  style: LeafiaTypography.titleMd.copyWith(
                    color: palette.onSurfaceCard,
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterXs),
                Text(
                  'Zero accounts, zero cloud tracking. Your plants and photos stay on this device.',
                  style: LeafiaTypography.bodySm.copyWith(
                    color: palette.textMuted,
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
