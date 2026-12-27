import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/core/services/soil_mix_validator.dart';

void main() {
  group('SoilMixValidator', () {
    test('accepts valid recipe summing to 100%', () {
      final result = SoilMixValidator.validate(
        mixName: 'Chunky Aroid Mix',
        ingredients: const [
          SoilMixIngredientInput(
            ingredientName: 'Coco Peat',
            percentage: 40,
            colorHex: '#C86D51',
          ),
          SoilMixIngredientInput(
            ingredientName: 'Vermicompost',
            percentage: 25,
            colorHex: '#2D5A43',
          ),
          SoilMixIngredientInput(
            ingredientName: 'Wood Charcoal',
            percentage: 20,
            colorHex: '#1B1C19',
          ),
          SoilMixIngredientInput(
            ingredientName: 'Coarse Sand',
            percentage: 15,
            colorHex: '#E09624',
          ),
        ],
      );

      expect(result.isValid, isTrue);
      expect(result.totalPercentage, 100);
      expect(result.errors, isEmpty);
    });

    test('rejects recipe totaling less than 100%', () {
      final result = SoilMixValidator.validate(
        mixName: 'Under 100',
        ingredients: const [
          SoilMixIngredientInput(
            ingredientName: 'Coco Peat',
            percentage: 60,
            colorHex: '#C86D51',
          ),
          SoilMixIngredientInput(
            ingredientName: 'Perlite',
            percentage: 30,
            colorHex: '#E3E3DE',
          ),
        ],
      );

      expect(result.isValid, isFalse);
      expect(result.totalPercentage, 90);
      expect(result.errors, isNotEmpty);
    });

    test('rejects recipe totaling more than 100%', () {
      final result = SoilMixValidator.validate(
        mixName: 'Over 100',
        ingredients: const [
          SoilMixIngredientInput(
            ingredientName: 'Coco Peat',
            percentage: 70,
            colorHex: '#C86D51',
          ),
          SoilMixIngredientInput(
            ingredientName: 'Perlite',
            percentage: 45,
            colorHex: '#E3E3DE',
          ),
        ],
      );

      expect(result.isValid, isFalse);
      expect(result.totalPercentage, 115);
    });

    test('rejects empty mix name, empty ingredients, <=0%, and duplicates', () {
      expect(
        () => SoilMixValidator.assertValid(
          mixName: '   ',
          ingredients: const [],
        ),
        throwsA(isA<SoilMixValidationException>()),
      );

      final zeroResult = SoilMixValidator.validate(
        mixName: 'Zero Pct',
        ingredients: const [
          SoilMixIngredientInput(
            ingredientName: 'Coco Peat',
            percentage: 100,
            colorHex: '#C86D51',
          ),
          SoilMixIngredientInput(
            ingredientName: 'Sand',
            percentage: 0,
            colorHex: '#E09624',
          ),
        ],
      );
      expect(zeroResult.isValid, isFalse);

      final duplicateResult = SoilMixValidator.validate(
        mixName: 'Duplicate Ingredients',
        ingredients: const [
          SoilMixIngredientInput(
            ingredientName: 'Perlite',
            percentage: 50,
            colorHex: '#E3E3DE',
          ),
          SoilMixIngredientInput(
            ingredientName: ' perlite ',
            percentage: 50,
            colorHex: '#C0C9C1',
          ),
        ],
      );
      expect(duplicateResult.isValid, isFalse);
    });
  });
}
