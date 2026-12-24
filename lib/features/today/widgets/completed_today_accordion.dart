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

    return Container(
      decoration: BoxDecoration(
        color: LeafiaColors.surfaceCard,
        borderRadius: LeafiaRadii.borderLg,
        border: Border.all(color: LeafiaColors.outlineSubtle),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A1B1C19),
            blurRadius: 10,
            spreadRadius: -2,
            offset: Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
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
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 18,
                              color: LeafiaColors.successLeaf,
                            ),
                            const SizedBox(width: LeafiaSpacing.gutterSm),
                            Text(
                              'Completed Today (${widget.items.length})',
                              style: LeafiaTypography.tabular(
                                LeafiaTypography.labelLg,
                              ),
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
                                  const Icon(
                                    Icons.check_rounded,
                                    size: 14,
                                    color: LeafiaColors.successLeaf,
                                  ),
                                  const SizedBox(width: LeafiaSpacing.gutterXs),
                                  Text(
                                    item.plant.nickname,
                                    style: LeafiaTypography.bodySm,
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
                    duration: LeafiaMotion.accordionToggleDuration,
                    curve: LeafiaMotion.accordionToggleCurve,
                    child: const Icon(
                      Icons.expand_more_rounded,
                      color: LeafiaColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: LeafiaMotion.accordionToggleDuration,
            curve: LeafiaMotion.accordionToggleCurve,
            alignment: Alignment.topCenter,
            child: _isExpanded
                ? Container(
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: LeafiaColors.outlineSubtle),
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
                                  color: LeafiaColors.sageTint,
                                  borderRadius: LeafiaRadii.borderSm,
                                ),
                                child: const Icon(
                                  Icons.local_florist_rounded,
                                  size: 18,
                                  color: LeafiaColors.forestGreen,
                                ),
                              ),
                              const SizedBox(width: LeafiaSpacing.gutterSm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.plant.nickname,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: LeafiaTypography.labelSm.copyWith(
                                        color: LeafiaColors.onSurfaceCard,
                                      ),
                                    ),
                                    Text(
                                      '${item.space.name} • ${_pastTenseAction(item.log.taskType)} ${_formatTime12h(item.log.loggedAt)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: LeafiaTypography.tabular(
                                        LeafiaTypography.bodySm,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: () => widget.onUndoItem(item),
                                style: TextButton.styleFrom(
                                  foregroundColor: LeafiaColors.forestGreen,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: LeafiaSpacing.gutterSm,
                                  ),
                                  minimumSize: const Size(48, 36),
                                ),
                                child: Text(
                                  'Undo',
                                  style: LeafiaTypography.labelSm.copyWith(
                                    color: LeafiaColors.forestGreen,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: LeafiaColors.successLeaf,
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
    );
  }
}
