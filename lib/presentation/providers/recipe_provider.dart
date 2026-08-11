import 'package:flutter/foundation.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/gemini_service.dart';
import '../../data/models/ingredient_model.dart';
import '../../data/models/recipe_model.dart';

class RecipeProvider extends ChangeNotifier {
  final StorageService storageService;
  List<RecipeModel> _recipes = [];
  bool _isGenerating = false;
  String? _apiKey;

  RecipeProvider(this.storageService) {
    _apiKey = storageService.getApiKey();
  }

  List<RecipeModel> get recipes => _recipes;
  bool get isGenerating => _isGenerating;
  String? get apiKey => _apiKey;

  Future<void> updateApiKey(String key) async {
    _apiKey = key;
    await storageService.saveApiKey(key);
    notifyListeners();
  }

  void setRecipes(List<RecipeModel> newRecipes) {
    _recipes = newRecipes;
    notifyListeners();
  }

  Future<void> generateRecipes(List<IngredientModel> pantryItems) async {
    _isGenerating = true;
    notifyListeners();

    try {
      final generated = await GeminiService.generateRecipesFromPantry(
        pantryItems: pantryItems,
        customApiKey: _apiKey,
      );
      _recipes = generated;
    } catch (e) {
      debugPrint("Recipe generation error: $e");
    } finally {
      _isGenerating = false;
      notifyListeners();
    }
  }
}
