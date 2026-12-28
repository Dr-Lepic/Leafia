import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/data/db/daos/recipes_dao.dart';
import 'package:material_ui/material_ui.dart';

/// Elevated botanical card displaying a saved fertilizer, NPK & dilution pills,
/// usage statistics, typical cadence, last applied timestamp, and edit action.
class FertilizerCard extends StatelessWidget {
  const FertilizerCard({
    super.key,
    required this.summary,
    required this.now,
    required this.onEdit,
  });

  final FertilizerSummary summary;
  final DateTime now;
  final VoidCallback onEdit;

  String _plantUsageLabel(int count) {
    return count == 1 ? 'Used by 1 plant' : 'Used by $count plants';
  }

  String _lastAppliedLabel() {
    final applied = summary.lastAppliedAt;
    if (applied == null) return 'Not applied yet';
    final today = AdaptiveWateringScheduler.dateOnly(now);
    final appliedDay = AdaptiveWateringScheduler.dateOnly(applied);
    final diffDays = today.difference(appliedDay).inDays;
    if (diffDays <= 0) return 'Last applied today';
    return 'Last applied ${diffDays}d ago';
  }

  String _formatNpk(String raw) {
    final trimmed = raw.trim();
    if (trimmed.toUpperCase().startsWith('NPK')) {
      return trimmed;
    }
    return 'NPK $trimmed';
  }

  @override
  Widget build(BuildContext context) {
    final fertilizer = summary.fertilizer;
    final npk = fertilizer.npkRatio?.trim();
    final dilution = fertilizer.defaultDilution?.trim();
    final notes = fertilizer.notes?.trim();

    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: context.leafia.sageBorder),
        boxShadow: context.leafia.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.leafia.sageTint,
                  borderRadius: LeafiaRadii.borderMd,
                ),
                child: Icon(
                  Icons.science_outlined,
                  size: 20,
                  color: context.leafia.forestGreen,
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fertilizer.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: LeafiaTypography.titleMd,
                    ),
                    if ((npk != null && npk.isNotEmpty) ||
                        (dilution != null && dilution.isNotEmpty)) ...[
                      const SizedBox(height: LeafiaSpacing.gutterXs),
                      Wrap(
                        spacing: LeafiaSpacing.gutterSm,
                        runSpacing: LeafiaSpacing.gutterXs,
                        children: [
                          if (npk != null && npk.isNotEmpty)
                            _MetaPill(
                              label: _formatNpk(npk),
                              backgroundColor: context.leafia.sageTint,
                              foregroundColor: context.leafia.onSageTint,
                            ),
                          if (dilution != null && dilution.isNotEmpty)
                            _MetaPill(
                              label: dilution,
                              backgroundColor: context.leafia.waterTint,
                              foregroundColor: context.leafia.onWaterTint,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Semantics(
                button: true,
                label: 'Edit ${fertilizer.name}',
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: ValueKey('edit-fertilizer-${fertilizer.id}'),
                    customBorder: const CircleBorder(),
                    onTap: onEdit,
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Center(
                        child: Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: context.leafia.forestGreen,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterXs,
            children: [
              _StatChip(
                icon: Icons.local_florist_outlined,
                label: _plantUsageLabel(summary.plantCount),
              ),
              if (summary.typicalIntervalDays != null)
                _StatChip(
                  icon: Icons.schedule_rounded,
                  label: 'Every ${summary.typicalIntervalDays}d',
                ),
              _StatChip(
                icon: Icons.history_rounded,
                label: _lastAppliedLabel(),
              ),
            ],
          ),
          if (notes != null && notes.isNotEmpty) ...[
            const SizedBox(height: LeafiaSpacing.gutterSm),
            Text(
              notes,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: LeafiaTypography.bodySm,
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterSm,
        vertical: LeafiaSpacing.gutterXs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: LeafiaRadii.borderFull,
      ),
      child: Text(
        label,
        style: LeafiaTypography.tabular(
          LeafiaTypography.labelSm,
        ).copyWith(color: foregroundColor),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterSm,
        vertical: LeafiaSpacing.gutterXs,
      ),
      decoration: BoxDecoration(
        color: context.leafia.surfaceSubtle,
        borderRadius: LeafiaRadii.borderFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: context.leafia.onSurfaceSubtle,
          ),
          const SizedBox(width: LeafiaSpacing.gutterXs),
          Text(
            label,
            style: LeafiaTypography.tabular(
              LeafiaTypography.labelSm,
            ).copyWith(color: context.leafia.onSurfaceSubtle),
          ),
        ],
      ),
    );
  }
}
