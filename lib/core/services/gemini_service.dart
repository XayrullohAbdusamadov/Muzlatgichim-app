import 'dart:convert';
import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../../data/models/ingredient_model.dart';
import '../../data/models/recipe_model.dart';

class GeminiAnalysisResult {
  final List<IngredientModel> detectedIngredients;
  final String wasteAlert;
  final List<RecipeModel> recipes;

  GeminiAnalysisResult({
    required this.detectedIngredients,
    required this.wasteAlert,
    required this.recipes,
  });
}

class GeminiService {
  static const String systemPrompt = '''
You are an expert culinary AI integrated into the "PantryPulse" app. Analyze the provided image/text of fridge ingredients and return ONLY raw JSON (no markdown formatting wrappers).

RULES:
1. Detect all visible food ingredients.
2. Assume basic staples exist (water, salt, pepper, oil, sugar).
3. Generate Uzbek recipes matching various categories (National, Fast Food, Turkish, European, Zero-Waste).
4. Eggs (Tuxum) must be categorized as 'other' (not 'dairy').
5. Return ONLY valid JSON matching this schema:

{
  "detected_ingredients": [
    {
      "name": "Mahsulot nomi (Uzbek)",
      "category": "vegetable | meat | dairy | fruit | condiment | other",
      "estimated_freshness": "fresh | use_soon | urgent"
    }
  ],
  "waste_alert": "Qaysi mahsulotni birinchi ishlatish kerakligi haqida qisqa maslahat (Uzbek)",
  "recipes": [
    {
      "id": "recipe_1",
      "title": "Taom nomi (Uzbek)",
      "prep_time_minutes": 15,
      "difficulty": "Oson | O'rtacha | Murakkab",
      "calories_approx": 350,
      "recipe_type": "national | fast_food | turkish | european | zero_waste | quick",
      "matching_ingredients": ["ishlatilgan masalliqlar"],
      "step_by_step_instructions": [
        "1-qadam...",
        "2-qadam..."
      ]
    }
  ]
}
''';

  /// Analyzes image bytes with Gemini 1.5 Flash Vision or falls back to intelligent Uzbek mock
  static Future<GeminiAnalysisResult> analyzeFridgeImage({
    required Uint8List imageBytes,
    String? customApiKey,
  }) async {
    if (customApiKey != null && customApiKey.isNotEmpty) {
      try {
        final model = GenerativeModel(
          model: 'gemini-1.5-flash',
          apiKey: customApiKey,
        );

        final content = [
          Content.multi([
            TextPart(systemPrompt),
            DataPart('image/jpeg', imageBytes),
          ])
        ];

        final response = await model.generateContent(content);
        final responseText = response.text;

        if (responseText != null && responseText.isNotEmpty) {
          final cleanJson = _cleanJsonString(responseText);
          final decoded = json.decode(cleanJson);
          return _parseJsonResult(decoded);
        }
      } catch (e) {
        // Fallback
      }
    }

    await Future.delayed(const Duration(seconds: 2));
    return _getMockAnalysisResult();
  }

  /// Generates recipes based on existing pantry ingredients
  static Future<List<RecipeModel>> generateRecipesFromPantry({
    required List<IngredientModel> pantryItems,
    String? customApiKey,
  }) async {
    final ingredientNames = pantryItems.map((e) => e.name).join(', ');

    if (customApiKey != null && customApiKey.isNotEmpty) {
      try {
        final model = GenerativeModel(
          model: 'gemini-1.5-flash',
          apiKey: customApiKey,
        );

        final prompt = '''
$systemPrompt

User current ingredients in fridge: $ingredientNames.

Generate diverse Uzbek recipes (National, Fast Food, Turkish, European, Zero-Waste).
''';

        final response = await model.generateContent([Content.text(prompt)]);
        final responseText = response.text;

        if (responseText != null && responseText.isNotEmpty) {
          final cleanJson = _cleanJsonString(responseText);
          final decoded = json.decode(cleanJson);
          final result = _parseJsonResult(decoded);
          return result.recipes;
        }
      } catch (e) {
        // Fallback
      }
    }

    await Future.delayed(const Duration(milliseconds: 1000));
    return _getMockRecipesForPantry(pantryItems);
  }

  static String _cleanJsonString(String raw) {
    String text = raw.trim();
    final match = RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(text);
    if (match != null && match.group(1) != null) {
      return match.group(1)!.trim();
    }
    return text;
  }

  static GeminiAnalysisResult _parseJsonResult(Map<String, dynamic> decoded) {
    final List<IngredientModel> ingredients = [];
    final now = DateTime.now();

    if (decoded['detected_ingredients'] != null) {
      for (var item in decoded['detected_ingredients']) {
        final freshnessStr = item['estimated_freshness'] ?? 'fresh';
        int days = 5;
        if (freshnessStr == 'urgent') days = 0;
        if (freshnessStr == 'use_soon') days = 2;

        ingredients.add(IngredientModel(
          id: 'scanned_${DateTime.now().microsecondsSinceEpoch}_${ingredients.length}',
          name: item['name'] ?? 'Mahsulot',
          category: item['category'] ?? 'other',
          quantity: 1.0,
          unit: 'dona',
          expirationDate: now.add(Duration(days: days)),
          addedDate: now,
        ));
      }
    }

    final wasteAlert = decoded['waste_alert'] ??
        'Bodring va Sut saqlash muddati 1-2 kunda tugaydi. Ularni birinchi bo\'lib ishlatishni tavsiya qilamiz!';

    final List<RecipeModel> recipes = [];
    if (decoded['recipes'] != null) {
      for (var r in decoded['recipes']) {
        recipes.add(RecipeModel(
          id: r['id'] ?? 'recipe_${recipes.length}',
          title: r['title'] ?? 'Mazali Taom',
          prepTimeMinutes: (r['prep_time_minutes'] as num?)?.toInt() ?? 15,
          difficulty: r['difficulty'] ?? 'Oson',
          caloriesApprox: (r['calories_approx'] as num?)?.toInt() ?? 380,
          matchingIngredients: List<String>.from(r['matching_ingredients'] ?? []),
          stepByStepInstructions: List<String>.from(r['step_by_step_instructions'] ?? []),
          recipeType: r['recipe_type'] ?? 'national',
        ));
      }
    }

    return GeminiAnalysisResult(
      detectedIngredients: ingredients,
      wasteAlert: wasteAlert,
      recipes: recipes.isNotEmpty ? recipes : _getMockRecipesForPantry(ingredients),
    );
  }

  static GeminiAnalysisResult _getMockAnalysisResult() {
    final now = DateTime.now();

    final scanned = [
      IngredientModel(
        id: 'scan_1',
        name: 'Bodring',
        category: 'vegetable',
        quantity: 1.0,
        unit: 'kg',
        expirationDate: now.add(const Duration(hours: 18)),
        addedDate: now,
      ),
      IngredientModel(
        id: 'scan_2',
        name: 'Pomidor',
        category: 'vegetable',
        quantity: 0.8,
        unit: 'kg',
        expirationDate: now.add(const Duration(days: 3)),
        addedDate: now,
      ),
      IngredientModel(
        id: 'scan_3',
        name: 'Sut',
        category: 'dairy',
        quantity: 1.0,
        unit: 'liter',
        expirationDate: now.add(const Duration(days: 1)),
        addedDate: now,
      ),
      IngredientModel(
        id: 'scan_4',
        name: 'Tuxum',
        category: 'other',
        quantity: 8.0,
        unit: 'dona',
        expirationDate: now.add(const Duration(days: 6)),
        addedDate: now,
      ),
      IngredientModel(
        id: 'scan_5',
        name: 'Mol go\'shti',
        category: 'meat',
        quantity: 1.5,
        unit: 'kg',
        expirationDate: now.add(const Duration(days: 5)),
        addedDate: now,
      ),
    ];

    return GeminiAnalysisResult(
      detectedIngredients: scanned,
      wasteAlert: "⚠️ Bodring va Sutning saqlash muddati 1-2 kunda tugaydi! Ularni birinchi bo'lib \"Isrofsiz Yozgi Salat\" yoki \"Turkcha Menemen\"da ishlatishni tavsiya qilamiz.",
      recipes: _getMockRecipesForPantry(scanned),
    );
  }

  static List<RecipeModel> _getMockRecipesForPantry(List<IngredientModel> items) {
    return [
      // 1. Milliy Taomlar
      RecipeModel(
        id: 'r_palov',
        title: 'Toshkentcha Palov',
        prepTimeMinutes: 60,
        difficulty: 'Murakkab',
        caloriesApprox: 650,
        recipeType: 'national',
        matchingIngredients: ['Mol go\'shti', 'Sabzi', 'Piyoz', 'Guruch'],
        missingIngredients: ['Zira', 'Noxot'],
        stepByStepInstructions: [
          "1-qadam: Qozonga yog' quyib, mol go'shtini qizarguncha qovuring.",
          "2-qadam: Piyoz solib oltin rangga kirguncha va sabzini solib yumshaguncha qovuring.",
          "3-qadam: Zirvakka suv quyib, zira va tuz solib past olovda 30 daqiqa qaynating.",
          "4-qadam: Yuvilgan guruchni tekis yoyib, suvini tortguncha pishiring va 20 daqiqa dam bering."
        ],
      ),
      RecipeModel(
        id: 'r_somsa',
        title: 'Qozon Somsa',
        prepTimeMinutes: 45,
        difficulty: 'O\'rtacha',
        caloriesApprox: 480,
        recipeType: 'national',
        matchingIngredients: ['Mol go\'shti', 'Piyoz', 'Un', 'Tuxum'],
        stepByStepInstructions: [
          "1-qadam: O'rtacha qattiqlikda xamir qoring va 15 daqiqa darmon bering.",
          "2-qadam: Go'sht va piyozni mayda to'g'rab, murch hamda zira bilan aralashtiring.",
          "3-qadam: Xamirdan zuvala uzib, qiyma solib somsa tuging va duxovkada 30 daqiqa pishiring."
        ],
      ),
      RecipeModel(
        id: 'r_shurva',
        title: 'Qaynatma Sho\'rva',
        prepTimeMinutes: 50,
        difficulty: 'Oson',
        caloriesApprox: 420,
        recipeType: 'national',
        matchingIngredients: ['Mol go\'shti', 'Pomidor', 'Ko\'katlar'],
        missingIngredients: ['Kartoshka', 'Sabzi'],
        stepByStepInstructions: [
          "1-qadam: Go'shtni sovuq suvli qozonga solib qaynating va ko'pigini oling.",
          "2-qadam: Piyoz, sabzi va pomidorni to'g'rab qozonga soling.",
          "3-qadam: Kartoshka va ziravorlar solib, past olovda 40 daqiqa pishiring."
        ],
      ),
      RecipeModel(
        id: 'r_manti',
        title: 'O\'zbekcha Manti',
        prepTimeMinutes: 55,
        difficulty: 'O\'rtacha',
        caloriesApprox: 520,
        recipeType: 'national',
        matchingIngredients: ['Mol go\'shti', 'Piyoz', 'Un'],
        stepByStepInstructions: [
          "1-qadam: Xamir yoyib, to'rtburchak shakllar kasing.",
          "2-qadam: Go'shtli qiymadan solib manti tuging.",
          "3-qadam: Qasqonda 45 daqiqa davomida bug'da pishiring."
        ],
      ),

      // 2. Fast Food
      RecipeModel(
        id: 'r_burger',
        title: 'Oziq-ovqatli Chizburger',
        prepTimeMinutes: 20,
        difficulty: 'Oson',
        caloriesApprox: 580,
        recipeType: 'fast_food',
        matchingIngredients: ['Mol go\'shti', 'Tuxum', 'Pomidor', 'Bodring'],
        missingIngredients: ['Burger noni', 'Pishloq'],
        stepByStepInstructions: [
          "1-qadam: Qiymadan kotleta yasab, tovada har bir tomonini 4 daqiqadan qovuring.",
          "2-qadam: Ustiga pishloq qo'yib eriting va burger nonini tosterda qizdiring.",
          "3-qadam: Sous surtib, pomidor, bodring va kotletani joylashtiring."
        ],
      ),
      RecipeModel(
        id: 'r_lavash',
        title: 'Tovuqli Pishloqli Lavash',
        prepTimeMinutes: 15,
        difficulty: 'Oson',
        caloriesApprox: 490,
        recipeType: 'fast_food',
        matchingIngredients: ['Pomidor', 'Bodring', 'Ko\'katlar'],
        missingIngredients: ['Lavash xamiri', 'Tovuq go\'shti', 'Mayonez'],
        stepByStepInstructions: [
          "1-qadam: Tovuq go'shtini qovurib, parrak qilib to'g'rang.",
          "2-qadam: Lavash xamiriga sous surtib, sabzavotlar va go'shtni oling.",
          "3-qadam: Zich qilib o'rab, grill tovada 2 daqiqa qarsillatib pishiring."
        ],
      ),
      RecipeModel(
        id: 'r_pizza',
        title: 'Pitsa Marqarita',
        prepTimeMinutes: 25,
        difficulty: 'O\'rtacha',
        caloriesApprox: 620,
        recipeType: 'fast_food',
        matchingIngredients: ['Pomidor', 'Un', 'Ko\'katlar'],
        missingIngredients: ['Motsarella pishlog\'i'],
        stepByStepInstructions: [
          "1-qadam: Pitsa xamirini yoyib, to'g'ralgan pomidor va sous surting.",
          "2-qadam: Ustidan mo'l-ko'l pishloq va bazilik ko'katini seping.",
          "3-qadam: Qizdirilgan duxovkada 220°C da 12 daqiqa pishiring."
        ],
      ),

      // 3. Turkcha Taomlar
      RecipeModel(
        id: 'r_menemen',
        title: 'Turkcha Menemen',
        prepTimeMinutes: 12,
        difficulty: 'Oson',
        caloriesApprox: 310,
        recipeType: 'turkish',
        matchingIngredients: ['Tuxum', 'Pomidor', 'Ko\'katlar'],
        missingIngredients: ['Qalamfir murch', 'Zaytun yog\'i'],
        stepByStepInstructions: [
          "1-qadam: Zaytun yog'ida qalampir va pomidorni yumshaguncha dimlang.",
          "2-qadam: Tuxumlarni chaqib, juda yengil aralashtiring.",
          "3-qadam: Qopqog'ini yopib 3 daqiqa pishiring va issiq pishloq bilan torting."
        ],
      ),
      RecipeModel(
        id: 'r_lahmacun',
        title: 'Turkcha Lahmacun',
        prepTimeMinutes: 30,
        difficulty: 'O\'rtacha',
        caloriesApprox: 440,
        recipeType: 'turkish',
        matchingIngredients: ['Mol go\'shti', 'Pomidor', 'Ko\'katlar', 'Un'],
        stepByStepInstructions: [
          "1-qadam: Yupqa lavash sifat xamir yoying.",
          "2-qadam: Qiymaga pomidor, piyoz va ziravorlar aralashtirib xamirga surting.",
          "3-qadam: Juda baland haroratda 7 daqiqa pishirib, limon siqib o'rang."
        ],
      ),
      RecipeModel(
        id: 'r_mercimek',
        title: 'Turkcha Mercimek Çorbası',
        prepTimeMinutes: 25,
        difficulty: 'Oson',
        caloriesApprox: 280,
        recipeType: 'turkish',
        matchingIngredients: ['Sabzi', 'Piyoz', 'Ko\'katlar'],
        missingIngredients: ['Qizil yasmiq (Lentil)', 'Sariyog\''],
        stepByStepInstructions: [
          "1-qadam: Piyoz va sabzini sariyog'da qovuring.",
          "2-qadam: Qizil yasmiq va suv quyib 20 daqiqa qaynating.",
          "3-qadam: Blenderda ezib, ustiga qizdirilgan qalampirli sariyog' quyib torting."
        ],
      ),

      // 4. Yevropa Taomlari
      RecipeModel(
        id: 'r_bolonyeze',
        title: 'Spagetti Bolonyeze',
        prepTimeMinutes: 30,
        difficulty: 'O\'rtacha',
        caloriesApprox: 540,
        recipeType: 'european',
        matchingIngredients: ['Mol go\'shti', 'Pomidor', 'Piyoz'],
        missingIngredients: ['Spagetti makaron'],
        stepByStepInstructions: [
          "1-qadam: Spagettini tuzli suvda al-dente holatida qaynating.",
          "2-qadam: Qiymani piyoz va pomidor sousi bilan 20 daqiqa dimlang.",
          "3-qadam: Spagetti ustiga sousni quyib, pishloq sepib torting."
        ],
      ),
      RecipeModel(
        id: 'r_sezar',
        title: 'Sezar Salati',
        prepTimeMinutes: 15,
        difficulty: 'Oson',
        caloriesApprox: 330,
        recipeType: 'european',
        matchingIngredients: ['Tuxum', 'Pomidor', 'Ko\'katlar'],
        missingIngredients: ['Tovuq filosi', 'Salat bargi', 'Suxarik'],
        stepByStepInstructions: [
          "1-qadam: Tovuq filosini qovurib parrak kasing.",
          "2-qadam: Salat bargi, cherri pomidor va suxariklarni idishga joylang.",
          "3-qadam: Sezar sousi va tuxum bilan bezatib torting."
        ],
      ),

      // 5. Zero-Waste (Isrofsiz)
      RecipeModel(
        id: 'r_zero_salad',
        title: 'Muddati Oz Qolgan Masalliqlar Salati',
        prepTimeMinutes: 8,
        difficulty: 'Oson',
        caloriesApprox: 180,
        recipeType: 'zero_waste',
        matchingIngredients: items.where((e) => e.freshnessStatus != FreshnessStatus.fresh).map((e) => e.name).toList(),
        stepByStepInstructions: [
          "1-qadam: Muddati tugayotgan sabzavot va masalliqlarni yuvib to'g'rang.",
          "2-qadam: Zaytun yog'i va murch solib tezda iste'mol qiling.",
          "3-qadam: Oziq-ovqat isrofgarchiligini 100% oldini oling!"
        ],
      ),
    ];
  }
}
