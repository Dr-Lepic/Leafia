import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:material_ui/material_ui.dart';

/// Soft-sage batch action banner shown when >= 2 tasks are due in one space.
class BatchZoneBanner extends StatelessWidget {
  const BatchZoneBanner({
    super.key,
    required this.spaceName,
    required this.dueCount,
    required this.onLogZone,
  });

  final String spaceName;
  final int dueCount;
  final VoidCallback onLogZone;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterLg,
        vertical: LeafiaSpacing.gutterMd,
      ),
      decoration: BoxDecoration(
        color: palette.sageTint,
        borderRadius: LeafiaRadii.borderLg,
        border: Border.all(color: palette.sageBorder),
      ),
      child: Row(
        children: [
          Icon(
            Icons.eco_rounded,
            size: 20,
            color: palette.forestGreen,
          ),
          const SizedBox(width: LeafiaSpacing.gutterSm),
          Expanded(
            child: Text(
              '$dueCount plants in $spaceName need care',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: LeafiaTypography.tabular(
                LeafiaTypography.bodyMd,
              ).copyWith(color: palette.onSageTint),
            ),
          ),
          const SizedBox(width: LeafiaSpacing.gutterSm),
          TactileButton(
            label: 'Log Zone',
            compact: true,
            backgroundColor: palette.forestGreen,
            foregroundColor: palette.onForestGreen,
            onPressed: onLogZone,
          ),
        ],
      ),
    );
  }
}
