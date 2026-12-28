import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/constants/app_version.dart';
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
    return Scaffold(
      backgroundColor: LeafiaColors.creamCanvas,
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
                                  color: LeafiaColors.surfaceCard,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: LeafiaColors.outlineSubtle,
                                  ),
                                  boxShadow: LeafiaShadows.pill,
                                ),
                                child: const Icon(
                                  Icons.arrow_back_rounded,
                                  size: 20,
                                  color: LeafiaColors.forestGreen,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: LeafiaSpacing.gutterSm),
                    const Expanded(
                      child: Text(
                        'Settings & Backup',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LeafiaTypography.headlineMd,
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
    return Container(
      key: const ValueKey('settings-about-section'),
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
      decoration: BoxDecoration(
        color: LeafiaColors.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: LeafiaColors.outlineSubtle),
        boxShadow: LeafiaShadows.card,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: LeafiaColors.sageTint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.eco_outlined,
              size: 20,
              color: LeafiaColors.forestGreen,
            ),
          ),
          const SizedBox(width: LeafiaSpacing.gutterMd),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Leafia v${AppVersion.versionName} • 100% Local & Offline',
                  style: LeafiaTypography.titleMd,
                ),
                SizedBox(height: LeafiaSpacing.gutterXs),
                Text(
                  'Zero accounts, zero cloud tracking. Your plants and photos stay on this device.',
                  style: LeafiaTypography.bodySm,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
