import 'dart:math' as math;

import 'package:leafia/app/theme.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:material_ui/material_ui.dart';

/// Scrubbable before/after growth comparison bottom sheet using a `0.0–1.0`
/// [Slider] and [ClipRect] split handle when `>= 2` growth photos exist, or a
/// full photo view for a single snapshot.
class GrowthTimelineSliderSheet extends StatefulWidget {
  const GrowthTimelineSliderSheet({
    super.key,
    required this.plantName,
    required this.photos,
    this.initialAfterIndex,
  });

  final String plantName;
  final List<GrowthPhoto> photos;
  final int? initialAfterIndex;

  @override
  State<GrowthTimelineSliderSheet> createState() =>
      _GrowthTimelineSliderSheetState();
}

class _GrowthTimelineSliderSheetState extends State<GrowthTimelineSliderSheet> {
  late int _beforeIndex;
  late int _afterIndex;
  double _splitPosition = 0.5;

  @override
  void initState() {
    super.initState();
    final count = widget.photos.length;
    if (count >= 2) {
      final candidateAfter = widget.initialAfterIndex ?? (count - 1);
      _afterIndex = candidateAfter.clamp(1, count - 1);
      _beforeIndex = _afterIndex > 0 ? 0 : 0;
    } else {
      _beforeIndex = 0;
      _afterIndex = 0;
    }
  }

  void _updateSplitFromDrag(double localDx, double maxWidth) {
    if (maxWidth <= 0) return;
    setState(() {
      _splitPosition = (localDx / maxWidth).clamp(0.0, 1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          LeafiaSpacing.gutterXl,
          LeafiaSpacing.gutterMd,
          LeafiaSpacing.gutterXl,
          LeafiaSpacing.gutterXl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.leafia.outlineSubtle,
                  borderRadius: LeafiaRadii.borderFull,
                ),
              ),
            ),
            const SizedBox(height: LeafiaSpacing.gutterLg),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Growth Timeline',
                        style: LeafiaTypography.headlineMd,
                      ),
                      Text(
                        widget.plantName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LeafiaTypography.bodySm,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close_rounded,
                    color: context.leafia.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: LeafiaSpacing.gutterMd),
            if (photos.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(LeafiaSpacing.section),
                decoration: BoxDecoration(
                  color: context.leafia.surfaceCard,
                  borderRadius: LeafiaRadii.borderXl,
                ),
                child: const Text(
                  'No growth photos captured yet.',
                  textAlign: TextAlign.center,
                  style: LeafiaTypography.bodyMd,
                ),
              )
            else if (photos.length == 1)
              _SinglePhotoView(photo: photos.first)
            else
              _ComparisonView(
                photos: photos,
                beforeIndex: _beforeIndex,
                afterIndex: _afterIndex,
                splitPosition: _splitPosition,
                onSplitChanged: (value) =>
                    setState(() => _splitPosition = value),
                onDragUpdate: _updateSplitFromDrag,
                onSelectBefore: (index) => setState(() => _beforeIndex = index),
                onSelectAfter: (index) => setState(() => _afterIndex = index),
              ),
          ],
        ),
      ),
    );
  }
}

class _SinglePhotoView extends StatelessWidget {
  const _SinglePhotoView({required this.photo});

  final GrowthPhoto photo;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: LeafiaRadii.borderXl,
          child: SizedBox(
            height: 260,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                PlantPhotoBox(
                  photoPath: photo.filePath,
                  fallbackLabel: formatShortMonthDay(photo.takenAt),
                ),
                Positioned(
                  left: LeafiaSpacing.gutterMd,
                  top: LeafiaSpacing.gutterMd,
                  child: _DateOverlayPill(
                    label: formatShortMonthDay(photo.takenAt),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (photo.note != null && photo.note!.trim().isNotEmpty) ...[
          const SizedBox(height: LeafiaSpacing.gutterMd),
          Text(photo.note!.trim(), style: LeafiaTypography.bodyMd),
        ],
        const SizedBox(height: LeafiaSpacing.gutterSm),
        const Text(
          'Capture one more ghost-overlay photo to unlock before/after comparison.',
          style: LeafiaTypography.bodySm,
        ),
      ],
    );
  }
}

class _ComparisonView extends StatelessWidget {
  const _ComparisonView({
    required this.photos,
    required this.beforeIndex,
    required this.afterIndex,
    required this.splitPosition,
    required this.onSplitChanged,
    required this.onDragUpdate,
    required this.onSelectBefore,
    required this.onSelectAfter,
  });

  final List<GrowthPhoto> photos;
  final int beforeIndex;
  final int afterIndex;
  final double splitPosition;
  final ValueChanged<double> onSplitChanged;
  final void Function(double localDx, double maxWidth) onDragUpdate;
  final ValueChanged<int> onSelectBefore;
  final ValueChanged<int> onSelectAfter;

  @override
  Widget build(BuildContext context) {
    final before = photos[beforeIndex];
    final after = photos[afterIndex];
    final beforeDate = formatShortMonthDay(before.takenAt);
    final afterDate = formatShortMonthDay(after.takenAt);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: LeafiaRadii.borderXl,
          child: SizedBox(
            height: 260,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final dividerX = (width * splitPosition).clamp(0.0, width);

                return GestureDetector(
                  onTapDown: (details) =>
                      onDragUpdate(details.localPosition.dx, width),
                  onHorizontalDragStart: (details) =>
                      onDragUpdate(details.localPosition.dx, width),
                  onHorizontalDragUpdate: (details) =>
                      onDragUpdate(details.localPosition.dx, width),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // After photo (base layer)
                      PlantPhotoBox(
                        photoPath: after.filePath,
                        fallbackColor: context.leafia.sageTint,
                        fallbackIconColor: context.leafia.forestGreen,
                        fallbackLabel: 'After • $afterDate',
                      ),
                      // Before photo (clipped layer)
                      ClipRect(
                        clipper: _HorizontalSplitClipper(splitPosition),
                        child: PlantPhotoBox(
                          photoPath: before.filePath,
                          fallbackColor: context.leafia.terracottaTint,
                          fallbackIconColor: context.leafia.onTerracottaTint,
                          fallbackLabel: 'Before • $beforeDate',
                        ),
                      ),
                      // Labels
                      Positioned(
                        left: LeafiaSpacing.gutterMd,
                        top: LeafiaSpacing.gutterMd,
                        child: _DateOverlayPill(label: 'Before • $beforeDate'),
                      ),
                      Positioned(
                        right: LeafiaSpacing.gutterMd,
                        top: LeafiaSpacing.gutterMd,
                        child: _DateOverlayPill(label: 'After • $afterDate'),
                      ),
                      // Vertical split line
                      Positioned(
                        left: (dividerX - 1).clamp(0.0, math.max(0.0, width - 2)),
                        top: 0,
                        bottom: 0,
                        child: Container(
                          width: 2,
                          color: context.leafia.surfaceCard,
                        ),
                      ),
                      // Center circular handle
                      Positioned(
                        left: (dividerX - 18).clamp(
                          0.0,
                          math.max(0.0, width - 36),
                        ),
                        top: 112,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: context.leafia.surfaceCard,
                            shape: BoxShape.circle,
                            boxShadow: context.leafia.pillShadow,
                            border: Border.all(
                              color: context.leafia.forestGreen,
                              width: 1.5,
                            ),
                          ),
                          child: Icon(
                            Icons.compare_arrows_rounded,
                            size: 18,
                            color: context.leafia.forestGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: LeafiaSpacing.gutterMd),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterXs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Before ($beforeDate)',
                style: LeafiaTypography.tabular(LeafiaTypography.labelSm),
              ),
              Text(
                '${(splitPosition * 100).round()}%',
                style: LeafiaTypography.tabular(
                  LeafiaTypography.labelSm,
                ).copyWith(color: context.leafia.forestGreen),
              ),
              Text(
                'After ($afterDate)',
                style: LeafiaTypography.tabular(LeafiaTypography.labelSm),
              ),
            ],
          ),
        ),
        Slider(
          key: const Key('growth-timeline-slider'),
          value: splitPosition,
          min: 0.0,
          max: 1.0,
          activeColor: context.leafia.forestGreen,
          inactiveColor: context.leafia.outlineSubtle,
          onChanged: onSplitChanged,
        ),
        if ((before.note != null && before.note!.trim().isNotEmpty) ||
            (after.note != null && after.note!.trim().isNotEmpty)) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
            decoration: BoxDecoration(
              color: context.leafia.surfaceCard,
              borderRadius: LeafiaRadii.borderMd,
              border: Border.all(color: context.leafia.outlineSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (before.note != null && before.note!.trim().isNotEmpty)
                  Text(
                    '$beforeDate: ${before.note!.trim()}',
                    style: LeafiaTypography.tabular(LeafiaTypography.bodySm),
                  ),
                if (after.note != null && after.note!.trim().isNotEmpty) ...[
                  if (before.note != null && before.note!.trim().isNotEmpty)
                    const SizedBox(height: LeafiaSpacing.gutterXs),
                  Text(
                    '$afterDate: ${after.note!.trim()}',
                    style: LeafiaTypography.tabular(LeafiaTypography.bodySm)
                        .copyWith(color: context.leafia.onSurfaceCard),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
        ],
        const Text('Before Snapshot', style: LeafiaTypography.labelSm),
        const SizedBox(height: LeafiaSpacing.gutterXs),
        _SnapshotPickerRow(
          photos: photos,
          selectedIndex: beforeIndex,
          onSelect: onSelectBefore,
        ),
        const SizedBox(height: LeafiaSpacing.gutterSm),
        const Text('After Snapshot', style: LeafiaTypography.labelSm),
        const SizedBox(height: LeafiaSpacing.gutterXs),
        _SnapshotPickerRow(
          photos: photos,
          selectedIndex: afterIndex,
          onSelect: onSelectAfter,
        ),
      ],
    );
  }
}

class _SnapshotPickerRow extends StatelessWidget {
  const _SnapshotPickerRow({
    required this.photos,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<GrowthPhoto> photos;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final textScale = (MediaQuery.textScalerOf(context).scale(12) / 12).clamp(
      1.0,
      2.5,
    );
    final rowHeight = (24.0 + 18.0 * textScale).clamp(40.0, 72.0);

    return SizedBox(
      height: rowHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: LeafiaSpacing.gutterSm),
        itemBuilder: (context, index) {
          final selected = index == selectedIndex;
          return ChoiceChip(
            selected: selected,
            onSelected: (_) => onSelect(index),
            label: Text(
              formatShortMonthDay(photos[index].takenAt),
              style: LeafiaTypography.tabular(
                LeafiaTypography.labelSm,
              ).copyWith(
                color: selected
                    ? context.leafia.onForestGreen
                    : context.leafia.onSurfaceCard,
              ),
            ),
            selectedColor: context.leafia.forestGreen,
            backgroundColor: context.leafia.surfaceCard,
            side: BorderSide(
              color: selected
                  ? context.leafia.forestGreen
                  : context.leafia.outlineSubtle,
            ),
            showCheckmark: false,
          );
        },
      ),
    );
  }
}

class _DateOverlayPill extends StatelessWidget {
  const _DateOverlayPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterMd,
        vertical: LeafiaSpacing.gutterXs,
      ),
      decoration: BoxDecoration(
        color: context.leafia.onCanvas.withValues(alpha: 0.72),
        borderRadius: LeafiaRadii.borderFull,
      ),
      child: Text(
        label,
        style: LeafiaTypography.tabular(
          LeafiaTypography.labelSm,
        ).copyWith(color: context.leafia.surfaceCard),
      ),
    );
  }
}

class _HorizontalSplitClipper extends CustomClipper<Rect> {
  const _HorizontalSplitClipper(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) {
    return Rect.fromLTWH(0, 0, size.width * fraction.clamp(0.0, 1.0), size.height);
  }

  @override
  bool shouldReclip(covariant _HorizontalSplitClipper oldClipper) {
    return oldClipper.fraction != fraction;
  }
}
