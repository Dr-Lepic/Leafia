import 'package:leafia/app/theme.dart';
import 'package:leafia/data/db/daos/recipes_dao.dart';
import 'package:material_ui/material_ui.dart';

/// Displays completed fertilizing history entries either as a compact 1–3 item
/// preview (on the Soil Mixes tab) or a full feed (on the Fertilizers tab).
class FeedingLogCard extends StatelessWidget {
  const FeedingLogCard({
    super.key,
    required this.entries,
    required this.now,
    this.compact = false,
    this.onViewAll,
  });

  final List<FeedingLogEntry> entries;
  final DateTime now;
  final bool compact;
  final VoidCallback? onViewAll;

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _formatDate(DateTime date) {
    final month = _months[(date.month - 1).clamp(0, 11)];
    if (date.year == now.year) {
      return '$month ${date.day}';
    }
    return '$month ${date.day}, ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final displayed = compact ? entries.take(3).toList() : entries;

    return Container(
      decoration: BoxDecoration(
        color: LeafiaColors.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: LeafiaColors.outlineSubtle),
        boxShadow: LeafiaShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: LeafiaRadii.borderXl,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: compact ? onViewAll : null,
          child: Padding(
            padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.eco_outlined,
                size: 20,
                color: LeafiaColors.forestGreen,
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              const Expanded(
                child: Text(
                  'Recent Feeding Log',
                  style: LeafiaTypography.titleMd,
                ),
              ),
              if (compact && onViewAll != null)
                Semantics(
                  button: true,
                  label: 'View all feeding logs',
                  child: InkWell(
                    key: const ValueKey('feeding-log-view-all'),
                    borderRadius: LeafiaRadii.borderFull,
                    onTap: onViewAll,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      child: Center(
                        widthFactor: 1.0,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: LeafiaSpacing.gutterSm,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'View all',
                                style: LeafiaTypography.labelSm.copyWith(
                                  color: LeafiaColors.forestGreen,
                                ),
                              ),
                              const SizedBox(width: 2),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: LeafiaColors.forestGreen,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          if (displayed.isEmpty)
            _EmptyFeedingLog(compact: compact)
          else
            Column(
              children: [
                for (var i = 0; i < displayed.length; i++) ...[
                  _FeedingLogRow(
                    entry: displayed[i],
                    dateLabel: _formatDate(displayed[i].log.loggedAt),
                  ),
                  if (i + 1 < displayed.length)
                    const Divider(
                      height: LeafiaSpacing.gutterLg,
                      color: LeafiaColors.outlineSubtle,
                    ),
                ],
              ],
            ),
        ],
      ),
          ),
        ),
      ),
    );
  }
}

class _FeedingLogRow extends StatelessWidget {
  const _FeedingLogRow({
    required this.entry,
    required this.dateLabel,
  });

  final FeedingLogEntry entry;
  final String dateLabel;

  @override
  Widget build(BuildContext context) {
    final fertilizerLabel = entry.fertilizerName?.trim().isNotEmpty == true
        ? entry.fertilizerName!.trim()
        : 'Fertilizer';
    final note = entry.log.notes?.trim();
    final dilution = entry.log.dilutionUsed?.trim();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: LeafiaColors.sageTint,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.spa_outlined,
            size: 16,
            color: LeafiaColors.forestGreen,
          ),
        ),
        const SizedBox(width: LeafiaSpacing.gutterMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      entry.plantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LeafiaTypography.labelLg,
                    ),
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  Text(
                    dateLabel,
                    style: LeafiaTypography.tabular(
                      LeafiaTypography.labelSm,
                    ).copyWith(color: LeafiaColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                dilution != null && dilution.isNotEmpty
                    ? '$fertilizerLabel • $dilution'
                    : fertilizerLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LeafiaTypography.tabular(
                  LeafiaTypography.bodySm,
                ).copyWith(color: LeafiaColors.onSageTint),
              ),
              if (note != null && note.isNotEmpty) ...[
                const SizedBox(height: LeafiaSpacing.gutterXs),
                Text(
                  note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: LeafiaTypography.bodySm,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyFeedingLog extends StatelessWidget {
  const _EmptyFeedingLog({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: compact ? LeafiaSpacing.gutterSm : LeafiaSpacing.gutterMd,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: LeafiaColors.surfaceSubtle,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.science_outlined,
              size: 20,
              color: LeafiaColors.textMuted,
            ),
          ),
          const SizedBox(width: LeafiaSpacing.gutterMd),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No feeding logs yet',
                  style: LeafiaTypography.labelLg,
                ),
                SizedBox(height: 2),
                Text(
                  'Completed fertilize tasks from Today or Plant Passport appear here.',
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
