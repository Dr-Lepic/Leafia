import 'package:leafia/app/theme.dart';
import 'package:leafia/data/db/daos/care_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:material_ui/material_ui.dart';

/// Collapsible bottom card listing care tasks completed today with per-item Undo.
class CompletedTodayAccordion extends StatefulWidget {
  const CompletedTodayAccordion({
    super.key,
    required this.items,
    required this.onUndoItem,
  });

  final List<CompletedCareLogItem> items;
  final ValueChanged<CompletedCareLogItem> onUndoItem;

  @override
  State<CompletedTodayAccordion> createState() =>
      _CompletedTodayAccordionState();
}

class _CompletedTodayAccordionState extends State<CompletedTodayAccordion> {
  bool _isExpanded = false;

  String _pastTenseAction(CareTaskType taskType) {
    return switch (taskType) {
      CareTaskType.water => 'Watered',
      CareTaskType.fertilize => 'Fed',
      CareTaskType.rotate => 'Rotated',
      CareTaskType.mist => 'Misted',
      CareTaskType.wipeLeaves => 'Wiped',
      CareTaskType.repot => 'Repotted',
      CareTaskType.treatment => 'Treated',
    };
  }

  String _formatTime12h(DateTime dt) {
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour12:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const SizedBox.shrink();
    }

    final palette = context.leafia;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final duration = disableAnimations
        ? Duration.zero
        : LeafiaMotion.accordionToggleDuration;

    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: LeafiaRadii.borderLg,
        border: Border.all(color: palette.outlineSubtle),
        boxShadow: palette.subtleShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            InkWell(
              onTap: () => setState(() => _isExpanded = !_isExpanded),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LeafiaSpacing.gutterLg,
                    vertical: LeafiaSpacing.gutterMd,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 18,
                                  color: palette.successLeaf,
                                ),
                                const SizedBox(width: LeafiaSpacing.gutterSm),
                                Text(
                                  'Completed Today (${widget.items.length})',
                                  style: LeafiaTypography.tabular(
                                    LeafiaTypography.labelLg,
                                  ).copyWith(color: palette.onSurfaceCard),
                                ),
                              ],
                            ),
                            if (!_isExpanded) ...[
                              const SizedBox(height: LeafiaSpacing.gutterXs),
                              Wrap(
                                spacing: LeafiaSpacing.gutterMd,
                                runSpacing: LeafiaSpacing.gutterXs,
                                children: widget.items.take(3).map((item) {
                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.check_rounded,
                                        size: 14,
                                        color: palette.successLeaf,
                                      ),
                                      const SizedBox(
                                        width: LeafiaSpacing.gutterXs,
                                      ),
                                      Text(
                                        item.plant.nickname,
                                        style: LeafiaTypography.bodySm.copyWith(
                                          color: palette.textMuted,
                                        ),
                                      ),
                                    ],
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                      AnimatedRotation(
                        turns: _isExpanded ? 0.5 : 0.0,
                        duration: duration,
                        curve: LeafiaMotion.accordionToggleCurve,
                        child: Icon(
                          Icons.expand_more_rounded,
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: duration,
              curve: LeafiaMotion.accordionToggleCurve,
              alignment: Alignment.topCenter,
              child: _isExpanded
                  ? Container(
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: palette.outlineSubtle),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(
                        LeafiaSpacing.gutterLg,
                        LeafiaSpacing.gutterSm,
                        LeafiaSpacing.gutterLg,
                        LeafiaSpacing.gutterMd,
                      ),
                      child: Column(
                        children: widget.items.map((item) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: LeafiaSpacing.gutterXs,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: palette.sageTint,
                                    borderRadius: LeafiaRadii.borderSm,
                                  ),
                                  child: Icon(
                                    Icons.local_florist_rounded,
                                    size: 18,
                                    color: palette.forestGreen,
                                  ),
                                ),
                                const SizedBox(width: LeafiaSpacing.gutterSm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.plant.nickname,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: LeafiaTypography.labelSm
                                            .copyWith(
                                              color: palette.onSurfaceCard,
                                            ),
                                      ),
                                      Text(
                                        '${item.space.name} • ${_pastTenseAction(item.log.taskType)} ${_formatTime12h(item.log.loggedAt)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: LeafiaTypography.tabular(
                                          LeafiaTypography.bodySm,
                                        ).copyWith(color: palette.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => widget.onUndoItem(item),
                                  style: TextButton.styleFrom(
                                    foregroundColor: palette.forestGreen,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: LeafiaSpacing.gutterSm,
                                    ),
                                    minimumSize: const Size(48, 48),
                                  ),
                                  child: Text(
                                    'Undo',
                                    style: LeafiaTypography.labelSm.copyWith(
                                      color: palette.forestGreen,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 18,
                                  color: palette.successLeaf,
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
