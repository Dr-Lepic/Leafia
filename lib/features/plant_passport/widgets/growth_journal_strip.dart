import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:material_ui/material_ui.dart';

/// Horizontal dated growth-photo timeline + prominent `sageTint`
/// `Add Ghost-Overlay Photo` button.
class GrowthJournalStrip extends StatelessWidget {
  const GrowthJournalStrip({
    super.key,
    required this.photos,
    required this.onAddGhostPhoto,
    required this.onTapPhoto,
    this.onComparePressed,
  });

  final List<GrowthPhoto> photos;
  final VoidCallback onAddGhostPhoto;
  final void Function(int index) onTapPhoto;
  final VoidCallback? onComparePressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final thumbCacheWidth = (112 * dpr).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterSm,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      'Growth Journal',
                      style: LeafiaTypography.headlineMd.copyWith(
                        color: palette.onCanvas,
                      ),
                    ),
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: LeafiaSpacing.gutterSm,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surfaceSubtle,
                      borderRadius: LeafiaRadii.borderFull,
                    ),
                    child: Text(
                      '${photos.length}',
                      style: LeafiaTypography.tabular(
                        LeafiaTypography.labelSm,
                      ).copyWith(color: palette.onSurfaceSubtle),
                    ),
                  ),
                ],
              ),
              if (photos.length >= 2 && onComparePressed != null)
                TactileButton(
                  label: 'Compare',
                  icon: Icons.compare_rounded,
                  compact: true,
                  backgroundColor: palette.surfaceCard,
                  foregroundColor: palette.forestGreen,
                  borderColor: palette.outlineSubtle,
                  onPressed: onComparePressed,
                ),
            ],
          ),
        ),
        const SizedBox(height: LeafiaSpacing.gutterMd),
        if (photos.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
            decoration: BoxDecoration(
              color: palette.surfaceCard,
              borderRadius: LeafiaRadii.borderXl,
              border: palette.cardBorder,
              boxShadow: palette.cardShadow,
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: palette.sageTint,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.photo_library_outlined,
                    size: 22,
                    color: palette.forestGreen,
                  ),
                ),
                const SizedBox(width: LeafiaSpacing.gutterMd),
                Expanded(
                  child: Text(
                    'Start your visual growth timeline. Each snapshot aligns over the last with a translucent ghost guide.',
                    style: LeafiaTypography.bodySm.copyWith(
                      color: palette.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height:
                108.0 +
                40.0 *
                    (MediaQuery.textScalerOf(context).scale(12) / 12).clamp(
                      1.0,
                      2.5,
                    ),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: LeafiaSpacing.gutterMd),
              itemBuilder: (context, index) {
                final photo = photos[index];
                final monthLabel = formatShortMonth(photo.takenAt);
                final dayLabel = formatShortMonthDay(photo.takenAt);
                final note = photo.note?.trim();

                return Semantics(
                  button: true,
                  label: 'Growth photo from $dayLabel',
                  child: Container(
                    width: 112,
                    decoration: BoxDecoration(
                      color: palette.surfaceCard,
                      borderRadius: LeafiaRadii.borderLg,
                      boxShadow: palette.cardShadow,
                      border: Border.all(color: palette.outlineSubtle),
                    ),
                    child: ClipRRect(
                      borderRadius: LeafiaRadii.borderLg,
                      child: Material(
                        color: palette.surfaceCard,
                        child: InkWell(
                          onTap: () => onTapPhoto(index),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                height: 88,
                                width: double.infinity,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    PlantPhotoBox(
                                      photoPath: photo.filePath,
                                      cacheWidth: thumbCacheWidth,
                                      fallbackIconSize: 28,
                                    ),
                                    Positioned(
                                      left: LeafiaSpacing.gutterSm,
                                      top: LeafiaSpacing.gutterSm,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: LeafiaSpacing.gutterSm,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: LeafiaColors.onCreamCanvas
                                              .withValues(alpha: 0.72),
                                          borderRadius: LeafiaRadii.borderFull,
                                        ),
                                        child: Text(
                                          monthLabel,
                                          style: LeafiaTypography.labelSm
                                              .copyWith(
                                                color: LeafiaColors.surfaceCard,
                                                fontSize: 11,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  LeafiaSpacing.gutterSm,
                                  LeafiaSpacing.gutterXs,
                                  LeafiaSpacing.gutterSm,
                                  LeafiaSpacing.gutterXs,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      dayLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: LeafiaTypography.tabular(
                                        LeafiaTypography.labelSm,
                                      ).copyWith(color: palette.onSurfaceCard),
                                    ),
                                    Text(
                                      (note != null && note.isNotEmpty)
                                          ? note
                                          : 'Tap to compare',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: LeafiaTypography.bodySm.copyWith(
                                        fontSize: 11,
                                        color: palette.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: LeafiaSpacing.gutterMd),
        TactileButton(
          label: 'Add Ghost-Overlay Photo',
          icon: Icons.filter_center_focus_rounded,
          backgroundColor: palette.sageTint,
          foregroundColor: palette.onSageTint,
          borderColor: palette.sageBorder,
          expand: true,
          onPressed: onAddGhostPhoto,
        ),
      ],
    );
  }
}
