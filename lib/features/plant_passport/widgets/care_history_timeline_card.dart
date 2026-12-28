import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:material_ui/material_ui.dart';

/// Reactive chronological feed of care logs for a plant (newest-first).
final plantCareHistoryStreamProvider =
    StreamProvider.family<List<CareLog>, int>((ref, plantId) {
      return ref.watch(careDaoProvider).watchCareLogsForPlant(plantId);
    });

/// Filter categories for [CareHistoryTimelineCard].
enum CareHistoryFilter {
  all('All'),
  water('Water'),
  fertilize('Fertilize'),
  rotate('Rotate Pot'),
  treatment('Treatment'),
  stillDamp('Still Damp'),
  mist('Mist'),
  wipeLeaves('Wipe Leaves'),
  repot('Repot');

  const CareHistoryFilter(this.label);

  final String label;

  bool matches(CareLog log) {
    return switch (this) {
      CareHistoryFilter.all => true,
      CareHistoryFilter.water => log.taskType == CareTaskType.water,
      CareHistoryFilter.fertilize => log.taskType == CareTaskType.fertilize,
      CareHistoryFilter.rotate => log.taskType == CareTaskType.rotate,
      CareHistoryFilter.treatment => log.taskType == CareTaskType.treatment,
      CareHistoryFilter.stillDamp =>
        log.action == CareLogAction.stillDampSnoozed,
      CareHistoryFilter.mist => log.taskType == CareTaskType.mist,
      CareHistoryFilter.wipeLeaves => log.taskType == CareTaskType.wipeLeaves,
      CareHistoryFilter.repot => log.taskType == CareTaskType.repot,
    };
  }
}

/// Filterable chronological care history timeline rendered inside Plant Passport.
class CareHistoryTimelineCard extends ConsumerStatefulWidget {
  const CareHistoryTimelineCard({super.key, required this.plantId});

  final int plantId;

  @override
  ConsumerState<CareHistoryTimelineCard> createState() =>
      _CareHistoryTimelineCardState();
}

class _CareHistoryTimelineCardState
    extends ConsumerState<CareHistoryTimelineCard> {
  static const int _initialVisibleLimit = 12;

  CareHistoryFilter _selectedFilter = CareHistoryFilter.all;
  bool _showAll = false;

  List<CareHistoryFilter> _availableFilters(List<CareLog> logs) {
    final filters = <CareHistoryFilter>[
      CareHistoryFilter.all,
      CareHistoryFilter.water,
      CareHistoryFilter.fertilize,
      CareHistoryFilter.rotate,
      CareHistoryFilter.treatment,
      CareHistoryFilter.stillDamp,
    ];

    final presentTaskTypes = logs.map((l) => l.taskType).toSet();
    if (presentTaskTypes.contains(CareTaskType.mist) ||
        _selectedFilter == CareHistoryFilter.mist) {
      filters.add(CareHistoryFilter.mist);
    }
    if (presentTaskTypes.contains(CareTaskType.wipeLeaves) ||
        _selectedFilter == CareHistoryFilter.wipeLeaves) {
      filters.add(CareHistoryFilter.wipeLeaves);
    }
    if (presentTaskTypes.contains(CareTaskType.repot) ||
        _selectedFilter == CareHistoryFilter.repot) {
      filters.add(CareHistoryFilter.repot);
    }

    return filters;
  }

  void _selectFilter(CareHistoryFilter filter) {
    if (_selectedFilter == filter) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedFilter = filter;
      _showAll = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final logsAsync = ref.watch(plantCareHistoryStreamProvider(widget.plantId));
    final logs = logsAsync.asData?.value ?? const <CareLog>[];
    final filteredLogs = logs.where(_selectedFilter.matches).toList();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final countLabel = _selectedFilter == CareHistoryFilter.all
        ? '${logs.length} ${logs.length == 1 ? 'entry' : 'entries'}'
        : '${filteredLogs.length} of ${logs.length}';

    return Column(
      key: const ValueKey('care-history-card'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Care History', style: LeafiaTypography.headlineMd),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: LeafiaSpacing.gutterSm,
                vertical: LeafiaSpacing.gutterXs,
              ),
              decoration: BoxDecoration(
                color: context.leafia.sageTint,
                borderRadius: LeafiaRadii.borderFull,
              ),
              child: Text(
                countLabel,
                style: LeafiaTypography.tabular(
                  LeafiaTypography.labelSm,
                ).copyWith(color: context.leafia.onSageTint),
              ),
            ),
          ],
        ),
        if (logs.isNotEmpty) ...[
          const SizedBox(height: LeafiaSpacing.gutterSm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final filter in _availableFilters(logs)) ...[
                  _FilterChip(
                    key: ValueKey('care-history-filter-${filter.name}'),
                    label: filter.label,
                    selected: _selectedFilter == filter,
                    disableAnimations: disableAnimations,
                    onTap: () => _selectFilter(filter),
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: LeafiaSpacing.gutterSm),
        if (logsAsync.hasError)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
            decoration: BoxDecoration(
              color: context.leafia.surfaceCard,
              borderRadius: LeafiaRadii.borderXl,
              border: context.leafia.cardBorder,
              boxShadow: context.leafia.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Could not load care history right now. Please try again.',
                  style: LeafiaTypography.bodySm.copyWith(
                    color: context.leafia.terracottaDeep,
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterSm),
                TactileButton.subtle(
                  label: 'Retry',
                  icon: Icons.refresh_rounded,
                  compact: true,
                  onPressed: () => ref.invalidate(
                    plantCareHistoryStreamProvider(widget.plantId),
                  ),
                ),
              ],
            ),
          )
        else if (logs.isEmpty)
          const _EmptyHistoryCard(
            title: 'No care logs yet',
            subtitle:
                'Water, feed, rotate, or log treatments to build a chronological care timeline for this plant.',
          )
        else if (filteredLogs.isEmpty)
          _EmptyHistoryCard(
            title: 'No ${_selectedFilter.label} logs yet',
            subtitle:
                'Try another category or clear the filter to view all recorded care activity.',
            onClearFilter: () => _selectFilter(CareHistoryFilter.all),
          )
        else
          _TimelineFeedCard(
            logs: _showAll
                ? filteredLogs
                : filteredLogs.take(_initialVisibleLimit).toList(),
            totalCount: filteredLogs.length,
            isExpanded: _showAll,
            onToggleExpand: filteredLogs.length > _initialVisibleLimit
                ? () => setState(() => _showAll = !_showAll)
                : null,
          ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.disableAnimations,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool disableAnimations;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Filter care history by $label',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: LeafiaRadii.borderFull,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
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
                  color: selected
                      ? context.leafia.forestGreen
                      : context.leafia.surfaceCard,
                  borderRadius: LeafiaRadii.borderFull,
                  border: Border.all(
                    color: selected
                        ? context.leafia.forestGreen
                        : context.leafia.outlineSubtle,
                  ),
                ),
                child: Text(
                  label,
                  style: LeafiaTypography.labelSm.copyWith(
                    color: selected
                        ? context.leafia.onForestGreen
                        : context.leafia.onSurfaceSubtle,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyHistoryCard extends StatelessWidget {
  const _EmptyHistoryCard({
    required this.title,
    required this.subtitle,
    this.onClearFilter,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onClearFilter;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('care-history-empty-state'),
      width: double.infinity,
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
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
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.history_rounded,
                  color: context.leafia.forestGreen,
                  size: 20,
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: LeafiaTypography.titleMd),
                    const SizedBox(height: LeafiaSpacing.gutterXs),
                    Text(subtitle, style: LeafiaTypography.bodySm),
                  ],
                ),
              ),
            ],
          ),
          if (onClearFilter != null) ...[
            const SizedBox(height: LeafiaSpacing.gutterMd),
            TactileButton.subtle(
              label: 'Show All Logs',
              compact: true,
              onPressed: onClearFilter,
            ),
          ],
        ],
      ),
    );
  }
}

class _TimelineFeedCard extends StatelessWidget {
  const _TimelineFeedCard({
    required this.logs,
    required this.totalCount,
    required this.isExpanded,
    this.onToggleExpand,
  });

  final List<CareLog> logs;
  final int totalCount;
  final bool isExpanded;
  final VoidCallback? onToggleExpand;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        boxShadow: context.leafia.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < logs.length; i++)
            _TimelineEntryRow(
              key: ValueKey('care-history-item-${logs[i].id}'),
              log: logs[i],
              isLast: i == logs.length - 1,
            ),
          if (onToggleExpand != null) ...[
            const SizedBox(height: LeafiaSpacing.gutterSm),
            Center(
              child: TactileButton.subtle(
                label: isExpanded
                    ? 'Show Recent'
                    : 'Show All $totalCount Entries',
                compact: true,
                onPressed: onToggleExpand,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TimelineEntryRow extends StatelessWidget {
  const _TimelineEntryRow({
    super.key,
    required this.log,
    required this.isLast,
  });

  final CareLog log;
  final bool isLast;

  ({Color bg, Color fg, IconData icon}) _taskVisuals(
    CareTaskType type,
    LeafiaPalette palette,
  ) {
    return switch (type) {
      CareTaskType.water => (
        bg: palette.waterTint,
        fg: palette.waterBlueDeep,
        icon: Icons.water_drop_rounded,
      ),
      CareTaskType.fertilize => (
        bg: palette.sageTint,
        fg: palette.forestGreen,
        icon: Icons.science_rounded,
      ),
      CareTaskType.rotate => (
        bg: palette.terracottaTint,
        fg: palette.terracottaDeep,
        icon: Icons.rotate_right_rounded,
      ),
      CareTaskType.mist => (
        bg: palette.waterTint,
        fg: palette.waterBlueDeep,
        icon: Icons.grain_rounded,
      ),
      CareTaskType.wipeLeaves => (
        bg: palette.sageTint,
        fg: palette.forestGreen,
        icon: Icons.cleaning_services_rounded,
      ),
      CareTaskType.repot => (
        bg: palette.terracottaTint,
        fg: palette.terracottaDeep,
        icon: Icons.yard_rounded,
      ),
      CareTaskType.treatment => (
        bg: palette.terracottaTint,
        fg: palette.terracottaDeep,
        icon: Icons.healing_rounded,
      ),
    };
  }

  ({Color bg, Color fg}) _actionPillColors(
    CareLogAction action,
    LeafiaPalette palette,
  ) {
    return switch (action) {
      CareLogAction.completed => (
        bg: palette.sageTint,
        fg: palette.onSageTint,
      ),
      CareLogAction.stillDampSnoozed => (
        bg: palette.waterTint,
        fg: palette.onWaterTint,
      ),
      CareLogAction.snoozed => (
        bg: palette.terracottaTint,
        fg: palette.onTerracottaTint,
      ),
      CareLogAction.skipped => (
        bg: palette.surfaceSubtle,
        fg: palette.onSurfaceSubtle,
      ),
    };
  }

  String _formatDateTime(DateTime dt) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${formatShortMonthDay(dt)}, ${dt.year} • $hour12:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final visuals = _taskVisuals(log.taskType, palette);
    final actionColors = _actionPillColors(log.action, palette);
    final dilution = log.dilutionUsed?.trim();
    final notes = log.notes?.trim();

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 36,
            child: Column(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: visuals.bg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(visuals.icon, size: 17, color: visuals.fg),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(
                        vertical: LeafiaSpacing.gutterXs,
                      ),
                      color: context.leafia.outlineSubtle,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: LeafiaSpacing.gutterMd),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: isLast ? 0 : LeafiaSpacing.gutterLg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          log.taskType.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LeafiaTypography.titleMd,
                        ),
                      ),
                      const SizedBox(width: LeafiaSpacing.gutterSm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: LeafiaSpacing.gutterSm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: actionColors.bg,
                          borderRadius: LeafiaRadii.borderFull,
                        ),
                        child: Text(
                          log.action.displayName,
                          style: LeafiaTypography.labelSm.copyWith(
                            color: actionColors.fg,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _formatDateTime(log.loggedAt),
                    style: LeafiaTypography.tabular(LeafiaTypography.bodySm),
                  ),
                  if (dilution != null && dilution.isNotEmpty) ...[
                    const SizedBox(height: LeafiaSpacing.gutterXs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: LeafiaSpacing.gutterSm,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: context.leafia.surfaceSubtle,
                        borderRadius: LeafiaRadii.borderSm,
                        border: Border.all(color: context.leafia.outlineSubtle),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.science_outlined,
                            size: 13,
                            color: context.leafia.forestGreen,
                          ),
                          const SizedBox(width: LeafiaSpacing.gutterXs),
                          Flexible(
                            child: Text(
                              'Dilution: $dilution',
                              style: LeafiaTypography.tabular(
                                LeafiaTypography.bodySm,
                              ).copyWith(color: context.leafia.onSurfaceSubtle),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (notes != null && notes.isNotEmpty) ...[
                    const SizedBox(height: LeafiaSpacing.gutterXs),
                    Text(
                      notes,
                      style: LeafiaTypography.bodyMd.copyWith(
                        color: context.leafia.onSurfaceSubtle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
