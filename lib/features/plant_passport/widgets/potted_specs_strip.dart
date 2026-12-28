import 'package:leafia/app/theme.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:material_ui/material_ui.dart';

/// 3-column soft-tinted potted specifications strip for Plant Passport:
/// Pot (terracottaTint), Mix (sageTint, tappable), and Watering (waterTint).
class PottedSpecsStrip extends StatelessWidget {
  const PottedSpecsStrip({
    super.key,
    required this.plant,
    this.soilMixName,
    this.waterSchedule,
    this.onTapMix,
  });

  final Plant plant;
  final String? soilMixName;
  final CareSchedule? waterSchedule;
  final VoidCallback? onTapMix;

  String _formatPotText() {
    final material = plant.potMaterial.displayName;
    final drainage = plant.hasDrainage ? 'Drainage' : 'No Drainage';
    final size = plant.potSizeInches;
    if (size != null) {
      final sizeStr = size == size.roundToDouble()
          ? size.toInt().toString()
          : size.toStringAsFixed(1);
      return '$material $sizeStr in ($drainage)';
    }
    return '$material ($drainage)';
  }

  String _formatWateringText() {
    final method = plant.wateringMethod.displayName;
    final schedule = waterSchedule;
    if (schedule == null) {
      return method;
    }
    final adaptiveSuffix = schedule.adaptiveEnabled ? ' (Adaptive)' : '';
    return '$method • ~${schedule.intervalDays}d$adaptiveSuffix';
  }

  @override
  Widget build(BuildContext context) {
    final mixText = (soilMixName != null && soilMixName!.trim().isNotEmpty)
        ? soilMixName!.trim()
        : 'Not assigned';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _SpecCard(
              label: 'Pot',
              value: _formatPotText(),
              icon: Icons.yard_rounded,
              backgroundColor: context.leafia.terracottaTint,
              foregroundColor: context.leafia.onTerracottaTint,
            ),
          ),
          const SizedBox(width: LeafiaSpacing.gutterSm),
          Expanded(
            child: _SpecCard(
              label: 'Mix',
              value: mixText,
              icon: Icons.layers_rounded,
              backgroundColor: context.leafia.sageTint,
              foregroundColor: context.leafia.onSageTint,
              trailingIcon: Icons.chevron_right_rounded,
              onTap: onTapMix,
            ),
          ),
          const SizedBox(width: LeafiaSpacing.gutterSm),
          Expanded(
            child: _SpecCard(
              label: 'Watering',
              value: _formatWateringText(),
              icon: Icons.water_drop_rounded,
              backgroundColor: context.leafia.waterTint,
              foregroundColor: context.leafia.onWaterTint,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecCard extends StatelessWidget {
  const _SpecCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    this.trailingIcon,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? trailingIcon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: LeafiaRadii.borderLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: foregroundColor),
              const SizedBox(width: LeafiaSpacing.gutterXs),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LeafiaTypography.labelSm.copyWith(
                    color: foregroundColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (trailingIcon != null)
                Icon(trailingIcon, size: 16, color: foregroundColor),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Text(
            value,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: LeafiaTypography.tabular(LeafiaTypography.bodySm).copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;

    return Semantics(
      button: true,
      label: '$label: $value',
      child: Material(
        color: Colors.transparent,
        borderRadius: LeafiaRadii.borderLg,
        child: InkWell(
          onTap: onTap,
          borderRadius: LeafiaRadii.borderLg,
          child: content,
        ),
      ),
    );
  }
}
