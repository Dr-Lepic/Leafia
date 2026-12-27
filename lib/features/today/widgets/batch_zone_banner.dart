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
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterLg,
        vertical: LeafiaSpacing.gutterMd,
      ),
      decoration: BoxDecoration(
        color: LeafiaColors.sageTint,
        borderRadius: LeafiaRadii.borderLg,
        border: Border.all(color: LeafiaColors.sageBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.eco_rounded,
            size: 20,
            color: LeafiaColors.forestGreen,
          ),
          const SizedBox(width: LeafiaSpacing.gutterSm),
          Expanded(
            child: Text(
              '$dueCount plants in $spaceName need care',
              style: LeafiaTypography.tabular(
                LeafiaTypography.bodyMd,
              ).copyWith(color: LeafiaColors.onSageTint),
            ),
          ),
          const SizedBox(width: LeafiaSpacing.gutterSm),
          TactileButton(
            label: 'Log Zone',
            compact: true,
            backgroundColor: LeafiaColors.forestGreen,
            foregroundColor: LeafiaColors.onForestGreen,
            onPressed: onLogZone,
          ),
        ],
      ),
    );
  }
}
