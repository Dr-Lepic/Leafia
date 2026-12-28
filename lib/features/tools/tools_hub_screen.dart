import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Botanical Tools & Lens Hub (`/tools`) providing 1-tap access to Leafia's
/// Light Meter, Plant Encyclopedia, Side-by-Side Compare, and upcoming AI Lens
/// & Plant Doctor tools without crowding the 4-tab bottom bar.
class ToolsHubScreen extends StatelessWidget {
  const ToolsHubScreen({super.key});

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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.leafia.canvas,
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
                          key: const ValueKey('tools-hub-back-button'),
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
                                  color: context.leafia.surfaceCard,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: context.leafia.outlineSubtle,
                                  ),
                                  boxShadow: context.leafia.pillShadow,
                                ),
                                child: Icon(
                                  Icons.arrow_back_rounded,
                                  size: 20,
                                  color: context.leafia.forestGreen,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: LeafiaSpacing.gutterSm),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Botanical Tools',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LeafiaTypography.headlineMd,
                          ),
                          Text(
                            'Offline-first sensors, guides & smart lens',
                            style: LeafiaTypography.bodySm,
                          ),
                        ],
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
                children: [
                  _ToolHubCard(
                    key: const ValueKey('tool-card-identify'),
                    icon: Icons.center_focus_weak_rounded,
                    iconBg: context.leafia.sageTint,
                    iconColor: context.leafia.forestGreen,
                    badge: 'AI Vision + Offline',
                    title: 'Identify Plant (FloraLens)',
                    subtitle:
                        'Snap a leaf photo with OpenRouter Vision or use the offline visual matcher, then add to My Plants or Wishlist.',
                    onTap: () => context.push('/tools/identify'),
                  ),
                  const SizedBox(height: LeafiaSpacing.gutterMd),
                  _ToolHubCard(
                    key: const ValueKey('tool-card-doctor'),
                    icon: Icons.healing_rounded,
                    iconBg: context.leafia.terracottaTint,
                    iconColor: context.leafia.terracottaDeep,
                    badge: '26+ Ailments • AI + Offline',
                    title: 'Sick Plant Doctor',
                    subtitle:
                        'Diagnose yellowing leaves, pests, or root rot via offline symptom triage or leaf photo AI, then start treatment.',
                    onTap: () => context.push('/tools/doctor'),
                  ),
                  const SizedBox(height: LeafiaSpacing.gutterMd),
                  _ToolHubCard(
                    key: const ValueKey('tool-card-botanist'),
                    icon: Icons.auto_awesome_rounded,
                    iconBg: context.leafia.sageTint,
                    iconColor: context.leafia.forestGreen,
                    badge: 'Plant-Aware Q&A',
                    title: 'AI Botanist Q&A',
                    subtitle:
                        'Ask tailored care questions using your plant\'s species, pot, soil mix, and light readings—with offline fallback tips.',
                    onTap: () => context.push('/tools/botanist'),
                  ),
                  const SizedBox(height: LeafiaSpacing.gutterMd),
                  _ToolHubCard(
                    key: const ValueKey('tool-card-light-meter'),
                    icon: Icons.wb_sunny_rounded,
                    iconBg: context.leafia.terracottaTint,
                    iconColor: context.leafia.terracottaDeep,
                    badge: '100% Offline',
                    title: 'Light Meter & Spot Evaluator',
                    subtitle:
                        'Measure real-time Lux & Foot-Candles, save readings to Spaces, and see which plants thrive there.',
                    onTap: () => context.push('/tools/light-meter'),
                  ),
                  const SizedBox(height: LeafiaSpacing.gutterMd),
                  _ToolHubCard(
                    key: const ValueKey('tool-card-encyclopedia'),
                    icon: Icons.menu_book_rounded,
                    iconBg: context.leafia.sageTint,
                    iconColor: context.leafia.forestGreen,
                    badge: '90+ Species',
                    title: 'Plant Encyclopedia & Toxicity',
                    subtitle:
                        'Browse indoor houseplants by light, pet safety, difficulty, or what fits your spaces.',
                    onTap: () => context.push('/explore'),
                  ),
                  const SizedBox(height: LeafiaSpacing.gutterMd),
                  _ToolHubCard(
                    key: const ValueKey('tool-card-compare'),
                    icon: Icons.compare_arrows_rounded,
                    iconBg: context.leafia.waterTint,
                    iconColor: context.leafia.waterBlueDeep,
                    badge: 'Side-by-Side',
                    title: 'Compare Two Species',
                    subtitle:
                        'Compare light, watering, humidity, temperature, soil pH, and pet toxicity side by side.',
                    onTap: () => context.push('/explore/compare'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolHubCard extends StatelessWidget {
  const _ToolHubCard({
    super.key,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String badge;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.leafia.surfaceCard,
      borderRadius: LeafiaRadii.borderXl,
      child: InkWell(
        borderRadius: LeafiaRadii.borderXl,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
          decoration: BoxDecoration(
            borderRadius: LeafiaRadii.borderXl,
            border: Border.all(color: context.leafia.outlineSubtle),
            boxShadow: context.leafia.cardShadow,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: LeafiaRadii.borderMd,
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: LeafiaSpacing.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: LeafiaSpacing.gutterSm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: context.leafia.surfaceSubtle,
                            borderRadius: LeafiaRadii.borderFull,
                          ),
                          child: Text(
                            badge,
                            style: LeafiaTypography.labelSm.copyWith(
                              fontSize: 11,
                              color: context.leafia.onSurfaceSubtle,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterXs),
                    Text(title, style: LeafiaTypography.titleMd),
                    const SizedBox(height: 4),
                    Text(subtitle, style: LeafiaTypography.bodySm),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.only(top: 12),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: context.leafia.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
