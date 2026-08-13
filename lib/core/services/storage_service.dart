import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/ingredient_model.dart';

class StorageService {
  static const String _pantryKey = 'pantry_pulse_ingredients';
  static const String _apiKeyKey = 'pantry_pulse_gemini_api_key';
  static const String _darkModeKey = 'pantry_pulse_dark_mode';

  final SharedPreferences prefs;

  StorageService(this.prefs);

  static Future<StorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    final service = StorageService(prefs);
    // If the pantry key is not set, initialize it with the default initial pantry.
    // This distinguishes between a new app install and an empty user-cleared pantry.
    if (!prefs.containsKey(_pantryKey)) {
      await service.savePantryItems(service._getDefaultInitialPantry());
    }
    return service;
  }

  // Load ingredients
  List<IngredientModel> getPantryItems() {
    final jsonString = prefs.getString(_pantryKey);
    if (jsonString == null || jsonString.isEmpty) {
      return _getDefaultInitialPantry();
    }
    try {
      final List<dynamic> list = json.decode(jsonString);
      return list.map((item) => IngredientModel.fromMap(item)).toList();
    } catch (e) {
      return _getDefaultInitialPantry();
    }
  }

  // Save ingredients
  Future<bool> savePantryItems(List<IngredientModel> items) async {
    final listMap = items.map((e) => e.toMap()).toList();
    return await prefs.setString(_pantryKey, json.encode(listMap));
  }

  // Overwrite local storage with default mock items
  Future<List<IngredientModel>> resetPantryToDefault() async {
    final defaultList = _getDefaultInitialPantry();
    await savePantryItems(defaultList);
    return defaultList;
  }

  // Overwrite local storage with empty list
  Future<List<IngredientModel>> clearAllPantryItems() async {
    await savePantryItems([]);
    return [];
  }

  // API Key
  String? getApiKey() {
    return prefs.getString(_apiKeyKey);
  }

  Future<bool> saveApiKey(String key) async {
    return await prefs.setString(_apiKeyKey, key.trim());
  }

  // Dark Mode
  bool isDarkMode() {
    return prefs.getBool(_darkModeKey) ?? false;
  }

  Future<bool> setDarkMode(bool value) async {
    return await prefs.setBool(_darkModeKey, value);
  }

  // Initial demo ingredients if user opens app for the first time
  List<IngredientModel> _getDefaultInitialPantry() {
    final now = DateTime.now();
    return [
      IngredientModel(
        id: '1',
        name: 'Sut',
        category: 'dairy',
        quantity: 1.0,
        unit: 'liter',
        expirationDate: now.add(const Duration(days: 1)), // Urgent / Use Soon
        addedDate: now.subtract(const Duration(days: 2)),
      ),
      IngredientModel(
        id: '2',
        name: 'Tuxum',
        category: 'other',
        quantity: 10.0,
        unit: 'dona',
        expirationDate: now.add(const Duration(days: 5)), // Fresh
        addedDate: now.subtract(const Duration(days: 1)),
      ),
      IngredientModel(
        id: '3',
        name: 'Bodring',
        category: 'vegetable',
        quantity: 0.5,
        unit: 'kg',
        expirationDate: now.add(const Duration(hours: 12)), // Urgent
        addedDate: now.subtract(const Duration(days: 4)),
      ),
      IngredientModel(
        id: '4',
        name: 'Pomidor',
        category: 'vegetable',
        quantity: 1.0,
        unit: 'kg',
        expirationDate: now.add(const Duration(days: 4)), // Fresh
        addedDate: now.subtract(const Duration(days: 1)),
      ),
      IngredientModel(
        id: '5',
        name: 'Mol go\'shti',
        category: 'meat',
        quantity: 1.5,
        unit: 'kg',
        expirationDate: now.add(const Duration(days: 7)), // Fresh
        addedDate: now,
      ),
      IngredientModel(
        id: '6',
        name: 'Olma',
        category: 'fruit',
        quantity: 2.0,
        unit: 'kg',
        expirationDate: now.add(const Duration(days: 2)), // Use Soon
        addedDate: now.subtract(const Duration(days: 3)),
      ),
    ];
  }
}
