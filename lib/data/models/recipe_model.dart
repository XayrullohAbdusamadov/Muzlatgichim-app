import 'dart:convert';

class RecipeModel {
  final String id;
  final String title;
  final int prepTimeMinutes;
  final String difficulty; // Oson | O'rtacha | Murakkab
  final int caloriesApprox;
  final List<String> matchingIngredients;
  final List<String> missingIngredients;
  final List<String> stepByStepInstructions;
  final String recipeType; // national | fast_food | turkish | european | zero_waste | quick

  RecipeModel({
    required this.id,
    required this.title,
    required this.prepTimeMinutes,
    required this.difficulty,
    required this.caloriesApprox,
    required this.matchingIngredients,
    this.missingIngredients = const [],
    required this.stepByStepInstructions,
    this.recipeType = 'national',
  });

  String get recipeTypeUzbek {
    switch (recipeType.toLowerCase()) {
      case 'national':
        return '🇺🇿 Milliy Taom';
      case 'fast_food':
        return '🍔 Fast Food';
      case 'turkish':
        return '🇹🇷 Turkcha Taom';
      case 'european':
        return '🍝 Yevropa Taomi';
      case 'zero_waste':
        return '🌱 Isrofsiz (Zero-Waste)';
      case 'quick':
        return '⚡ Tez va Oson';
      default:
        return '🍳 Mazali Taom';
    }
  }

  String get recipeEmoji {
    final titleLower = title.toLowerCase();
    if (titleLower.contains('burger')) return '🍔';
    if (titleLower.contains('lavash') || titleLower.contains('shaurma')) return '🌯';
    if (titleLower.contains('pitsa') || titleLower.contains('pizza') || titleLower.contains('pide')) return '🍕';
    if (titleLower.contains('lahmacun')) return '🥙';
    if (titleLower.contains('kebab') || titleLower.contains('shashlik')) return '🍢';
    if (titleLower.contains('osh') || titleLower.contains('palov')) return '🍲';
    if (titleLower.contains('somsa')) return '🥟';
    if (titleLower.contains('manti')) return '🥟';
    if (titleLower.contains('shurva') || titleLower.contains("sho'rva") || titleLower.contains('corbasi') || titleLower.contains('sup')) return '🥣';
    if (titleLower.contains('spagetti') || titleLower.contains('lagmon') || titleLower.contains("lag'mon") || titleLower.contains('pasta')) return '🍝';
    if (titleLower.contains('salat')) return '🥗';
    if (titleLower.contains('naggets') || titleLower.contains('tovuq')) return '🍗';
    if (titleLower.contains('tuxum') || titleLower.contains('omlet') || titleLower.contains('menemen')) return '🍳';
    if (recipeType == 'zero_waste') return '🌱';
    return '🥘';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'prep_time_minutes': prepTimeMinutes,
      'difficulty': difficulty,
      'calories_approx': caloriesApprox,
      'matching_ingredients': matchingIngredients,
      'missing_ingredients': missingIngredients,
      'step_by_step_instructions': stepByStepInstructions,
      'recipe_type': recipeType,
    };
  }

  factory RecipeModel.fromMap(Map<String, dynamic> map) {
    return RecipeModel(
      id: map['id'] ?? 'recipe_${DateTime.now().millisecondsSinceEpoch}',
      title: map['title'] ?? 'Noma\'lum Taom',
      prepTimeMinutes: (map['prep_time_minutes'] as num?)?.toInt() ?? 20,
      difficulty: map['difficulty'] ?? 'Oson',
      caloriesApprox: (map['calories_approx'] as num?)?.toInt() ?? 350,
      matchingIngredients: List<String>.from(map['matching_ingredients'] ?? []),
      missingIngredients: List<String>.from(map['missing_ingredients'] ?? []),
      stepByStepInstructions: List<String>.from(map['step_by_step_instructions'] ?? []),
      recipeType: map['recipe_type'] ?? 'national',
    );
  }

  String toJson() => json.encode(toMap());

  factory RecipeModel.fromJson(String source) =>
      RecipeModel.fromMap(json.decode(source));
}
