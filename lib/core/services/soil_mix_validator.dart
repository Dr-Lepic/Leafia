/// Input payload for an ingredient row in a custom soil mix recipe.
class SoilMixIngredientInput {
  const SoilMixIngredientInput({
    required this.ingredientName,
    required this.percentage,
    required this.colorHex,
  });

  final String ingredientName;
  final int percentage;
  final String colorHex;
}

/// Thrown when a soil mix recipe fails validation before persistence.
class SoilMixValidationException implements Exception {
  SoilMixValidationException(this.errors);

  final List<String> errors;

  @override
  String toString() => 'SoilMixValidationException(${errors.join('; ')})';
}

/// Validation summary returned by [SoilMixValidator.validate].
class SoilMixValidationResult {
  const SoilMixValidationResult({
    required this.isValid,
    required this.totalPercentage,
    required this.errors,
  });

  final bool isValid;
  final int totalPercentage;
  final List<String> errors;
}

/// Validates soil mix recipes so every saved mix sums to exactly 100%.
abstract final class SoilMixValidator {
  static SoilMixValidationResult validate({
    required String mixName,
    required List<SoilMixIngredientInput> ingredients,
  }) {
    final errors = <String>[];

    if (mixName.trim().isEmpty) {
      errors.add('Mix name cannot be empty.');
    }

    if (ingredients.isEmpty) {
      errors.add('At least one ingredient is required.');
    }

    var total = 0;
    final seenNames = <String>{};

    for (var i = 0; i < ingredients.length; i++) {
      final item = ingredients[i];
      final trimmedName = item.ingredientName.trim();
      if (trimmedName.isEmpty) {
        errors.add('Ingredient #${i + 1} name cannot be empty.');
      } else {
        final key = trimmedName.toLowerCase();
        if (!seenNames.add(key)) {
          errors.add('Duplicate ingredient "$trimmedName".');
        }
      }

      if (item.percentage <= 0 || item.percentage > 100) {
        errors.add(
          'Ingredient "${trimmedName.isEmpty ? '#${i + 1}' : trimmedName}" '
          'percentage must be between 1 and 100.',
        );
      }

      total += item.percentage;
    }

    if (ingredients.isNotEmpty && total != 100) {
      errors.add('Ingredient percentages must total 100% (currently $total%).');
    }

    return SoilMixValidationResult(
      isValid: errors.isEmpty,
      totalPercentage: total,
      errors: List.unmodifiable(errors),
    );
  }

  /// Throws [SoilMixValidationException] when validation fails.
  static void assertValid({
    required String mixName,
    required List<SoilMixIngredientInput> ingredients,
  }) {
    final result = validate(mixName: mixName, ingredients: ingredients);
    if (!result.isValid) {
      throw SoilMixValidationException(result.errors);
    }
  }
}
