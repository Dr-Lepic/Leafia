import 'package:leafia/app/theme.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/seed/plant_encyclopedia.dart';
import 'package:material_ui/material_ui.dart';

/// Color & icon styling tokens for a [ToxicityLevel].
({Color bg, Color fg, Color border, IconData icon}) toxicityStyle(
  ToxicityLevel level, [
  LeafiaPalette? palette,
]) {
  final p = palette ?? LeafiaPalette.light();
  return switch (level) {
    ToxicityLevel.safe => (
      bg: p.sageTint,
      fg: p.onSageTint,
      border: p.sageBorder,
      icon: Icons.check_circle_outline_rounded,
    ),
    ToxicityLevel.mildIrritant => (
      bg: p.surfaceSubtle,
      fg: p.onSurfaceCard,
      border: p.sunAmber,
      icon: Icons.info_outline_rounded,
    ),
    ToxicityLevel.toxic => (
      bg: p.terracottaTint,
      fg: p.onTerracottaTint,
      border: p.terracottaClay,
      icon: Icons.warning_amber_rounded,
    ),
  };
}

/// Opens a detailed Cats / Dogs / Humans toxicity breakdown bottom sheet.
Future<void> showToxicityBreakdownSheet(
  BuildContext context, {
  required String plantTitle,
  String? speciesSubtitle,
  required PlantToxicityProfile profile,
  bool isEncyclopediaMatch = true,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ToxicityBreakdownSheet(
      plantTitle: plantTitle,
      speciesSubtitle: speciesSubtitle,
      profile: profile,
      isEncyclopediaMatch: isEncyclopediaMatch,
    ),
  );
}

/// Reusable Cats / Dogs / Humans granular toxicity card used in both
/// `SpeciesDetailScreen` and `PlantPassportScreen`.
class ToxicityBreakdownCard extends StatelessWidget {
  const ToxicityBreakdownCard({
    super.key,
    required this.profile,
    this.title = 'Toxicity & Pet Safety',
    this.subtitle,
    this.showFullDetails = true,
    this.onTap,
  });

  final PlantToxicityProfile profile;
  final String title;
  final String? subtitle;
  final bool showFullDetails;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final badge = toxicityStyle(profile.worstLevel, context.leafia);
    final summaryLabel = profile.isCompletelySafe
        ? 'Pet & Home Safe'
        : profile.isPetSafe
        ? 'Pet-Safe'
        : profile.worstLevel == ToxicityLevel.mildIrritant
        ? 'Mild Irritant'
        : 'Toxic Warning';

    final cardContent = Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(
          color: profile.isPetSafe
              ? context.leafia.outlineSubtle
              : context.leafia.terracottaTint,
        ),
        boxShadow: context.leafia.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: badge.bg,
                  shape: BoxShape.circle,
                ),
                child: Icon(badge.icon, size: 20, color: badge.fg),
              ),
              const SizedBox(width: LeafiaSpacing.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: LeafiaTypography.titleMd),
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Text(subtitle!, style: LeafiaTypography.bodySm),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.gutterSm,
                  vertical: LeafiaSpacing.gutterXs,
                ),
                decoration: BoxDecoration(
                  color: badge.bg,
                  borderRadius: LeafiaRadii.borderFull,
                ),
                child: Text(
                  summaryLabel,
                  style: LeafiaTypography.labelSm.copyWith(color: badge.fg),
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: LeafiaSpacing.gutterXs),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: context.leafia.textMuted,
                ),
              ],
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          Row(
            children: [
              Expanded(
                child: _AudienceSafetyPill(
                  audience: 'Cats',
                  icon: Icons.pets_rounded,
                  level: profile.cats,
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: _AudienceSafetyPill(
                  audience: 'Dogs',
                  icon: Icons.pets_outlined,
                  level: profile.dogs,
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: _AudienceSafetyPill(
                  audience: 'Humans',
                  icon: Icons.person_outline_rounded,
                  level: profile.humans,
                ),
              ),
            ],
          ),
          if (showFullDetails) ...[
            const SizedBox(height: LeafiaSpacing.gutterMd),
            _DetailRow(
              label: 'Compound',
              value: profile.toxinCompound,
            ),
            const SizedBox(height: LeafiaSpacing.gutterSm),
            _DetailRow(
              label: 'Symptoms',
              value: profile.symptoms,
            ),
            const SizedBox(height: LeafiaSpacing.gutterSm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
              decoration: BoxDecoration(
                color: profile.isPetSafe
                    ? context.leafia.sageTint
                    : context.leafia.terracottaTint,
                borderRadius: LeafiaRadii.borderBase,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 16,
                    color: profile.isPetSafe
                        ? context.leafia.onSageTint
                        : context.leafia.onTerracottaTint,
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  Expanded(
                    child: Text(
                      profile.safetyTip,
                      style: LeafiaTypography.bodySm.copyWith(
                        color: profile.isPetSafe
                            ? context.leafia.onSageTint
                            : context.leafia.onTerracottaTint,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (onTap != null) ...[
            const SizedBox(height: LeafiaSpacing.gutterSm),
            Text(
              'Tap for toxin compound, symptoms & placement safety tip',
              style: LeafiaTypography.bodySm.copyWith(
                color: context.leafia.forestGreen,
              ),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return cardContent;
    return Semantics(
      button: true,
      label: '$title, $summaryLabel. Tap for full toxicity breakdown.',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: LeafiaRadii.borderXl,
          child: cardContent,
        ),
      ),
    );
  }
}

class _AudienceSafetyPill extends StatelessWidget {
  const _AudienceSafetyPill({
    required this.audience,
    required this.icon,
    required this.level,
  });

  final String audience;
  final IconData icon;
  final ToxicityLevel level;

  @override
  Widget build(BuildContext context) {
    final style = toxicityStyle(level, context.leafia);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterSm,
        vertical: LeafiaSpacing.gutterSm,
      ),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: LeafiaRadii.borderBase,
        border: Border.all(color: style.border.withValues(alpha: 0.45)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 16, color: style.fg),
          const SizedBox(height: LeafiaSpacing.gutterXs),
          Text(
            audience,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LeafiaTypography.labelSm.copyWith(
              color: context.leafia.onSurfaceCard,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            level.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: LeafiaTypography.labelSm.copyWith(
              color: style.fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: LeafiaTypography.labelSm),
        const SizedBox(height: 2),
        Text(value, style: LeafiaTypography.bodyMd),
      ],
    );
  }
}

class _ToxicityBreakdownSheet extends StatelessWidget {
  const _ToxicityBreakdownSheet({
    required this.plantTitle,
    required this.speciesSubtitle,
    required this.profile,
    required this.isEncyclopediaMatch,
  });

  final String plantTitle;
  final String? speciesSubtitle;
  final PlantToxicityProfile profile;
  final bool isEncyclopediaMatch;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.vertical(top: Radius.circular(LeafiaRadii.xl)),
      child: Container(
        color: context.leafia.canvas,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              LeafiaSpacing.pageMargin,
              LeafiaSpacing.gutterSm,
              LeafiaSpacing.pageMargin,
              LeafiaSpacing.section,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: context.leafia.outlineSubtle,
                      borderRadius: LeafiaRadii.borderFull,
                    ),
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterMd),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$plantTitle Safety',
                            style: LeafiaTypography.headlineMd,
                          ),
                          if (speciesSubtitle != null &&
                              speciesSubtitle!.trim().isNotEmpty)
                            Text(
                              speciesSubtitle!.trim(),
                              style: LeafiaTypography.bodySm,
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        Icons.close_rounded,
                        color: context.leafia.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: LeafiaSpacing.gutterMd),
                ToxicityBreakdownCard(
                  profile: profile,
                  title: 'Cats, Dogs & Humans Breakdown',
                  subtitle: isEncyclopediaMatch
                      ? 'Matched from Leafia Offline Encyclopedia'
                      : 'Based on plant pet-safety setting',
                  showFullDetails: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
