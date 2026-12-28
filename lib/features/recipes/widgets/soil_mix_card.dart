import 'package:leafia/app/theme.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/daos/recipes_dao.dart';
import 'package:leafia/features/recipes/widgets/animated_ratio_bar.dart';
import 'package:material_ui/material_ui.dart';

/// Elevated botanical recipe card showing a soil mix, plant usage badge,
/// animated proportional ratio bar, and 2-column ingredient legend.
class SoilMixCard extends StatelessWidget {
  const SoilMixCard({
    super.key,
    required this.item,
    required this.onEdit,
  });

  final SoilMixWithIngredients item;
  final VoidCallback onEdit;

  String _plantUsageLabel(int count) {
    return count == 1 ? 'Used by 1 plant' : 'Used by $count plants';
  }

  @override
  Widget build(BuildContext context) {
    final mix = item.mix;
    final notes = mix.notes?.trim();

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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mix.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: LeafiaTypography.titleMd,
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterXs),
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
                        _plantUsageLabel(item.plantCount),
                        style: LeafiaTypography.tabular(
                          LeafiaTypography.labelSm,
                        ).copyWith(color: context.leafia.onSageTint),
                      ),
                    ),
                    if (notes != null && notes.isNotEmpty) ...[
                      const SizedBox(height: LeafiaSpacing.gutterSm),
                      Text(
                        notes,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: LeafiaTypography.bodySm,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Semantics(
                button: true,
                label: 'Edit ${mix.name}',
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: ValueKey('edit-soil-mix-${mix.id}'),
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
          AnimatedRatioBar(ingredients: item.ingredients),
          if (item.ingredients.isNotEmpty) ...[
            const SizedBox(height: LeafiaSpacing.gutterMd),
            _IngredientLegendGrid(ingredients: item.ingredients),
          ],
        ],
      ),
    );
  }
}

class _IngredientLegendGrid extends StatelessWidget {
  const _IngredientLegendGrid({required this.ingredients});

  final List<SoilMixIngredient> ingredients;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < ingredients.length; i += 2) {
      final left = ingredients[i];
      final right = i + 1 < ingredients.length ? ingredients[i + 1] : null;
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _LegendItem(ingredient: left)),
            const SizedBox(width: LeafiaSpacing.gutterMd),
            Expanded(
              child: right != null
                  ? _LegendItem(ingredient: right)
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
      if (i + 2 < ingredients.length) {
        rows.add(const SizedBox(height: LeafiaSpacing.gutterSm));
      }
    }
    return Column(children: rows);
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.ingredient});

  final SoilMixIngredient ingredient;

  @override
  Widget build(BuildContext context) {
    final dotColor = SoilIngredientPalette.resolveColor(ingredient.colorHex);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: LeafiaSpacing.gutterSm),
        Expanded(
          child: Text(
            '${ingredient.percentage}% ${ingredient.ingredientName}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: LeafiaTypography.tabular(
              LeafiaTypography.bodySm,
            ).copyWith(color: context.leafia.onSurfaceCard),
          ),
        ),
      ],
    );
  }
}
