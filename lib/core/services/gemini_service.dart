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
      RecipeModel(
        id: 'r_lagman',
        title: 'Uyg\'urcha Lag\'mon',
        prepTimeMinutes: 45,
        difficulty: 'Murakkab',
        caloriesApprox: 580,
        recipeType: 'national',
        matchingIngredients: ['Mol go\'shti', 'Pomidor', 'Piyoz', 'Un', 'Sabzi'],
        missingIngredients: ['Sarimsoq', 'Jusay', 'Kashnich'],
        stepByStepInstructions: [
          "1-qadam: Cho'zma xamir tayyorlab, qaynab turgan suvda pishirib oling.",
          "2-qadam: Go'sht va sabzavotlarni somoncha to'g'rab, baland olovda qovuring.",
          "3-qadam: Sousga pomidor pastasi va ozgina suv solib dimlang va xamir ustiga solib torting."
        ],
      ),
      RecipeModel(
        id: 'r_qozon_kabob',
        title: 'Toshkentcha Qozon Kabob',
        prepTimeMinutes: 40,
        difficulty: 'O\'rtacha',
        caloriesApprox: 710,
        recipeType: 'national',
        matchingIngredients: ['Mol go\'shti', 'Piyoz'],
        missingIngredients: ['Kartoshka', 'Zira', 'Kashnich urug\'i'],
        stepByStepInstructions: [
          "1-qadam: Go'shtni yirik bo'laklarga bo'lib, ziravorlar bilan marinadlang.",
          "2-qadam: Qozonda avval kartoshkalarni oltin ranggacha qovurib oling, so'ng go'shtni qizartiring.",
          "3-qadam: Qozon tubiga kartoshka, ustiga go'shtni terib, ozgina suv quying va 40 daqiqa past olovda dimlang."
        ],
      ),
      RecipeModel(
        id: 'r_shashlik',
        title: 'Klassik Shashlik',
        prepTimeMinutes: 30,
        difficulty: 'O\'rtacha',
        caloriesApprox: 480,
        recipeType: 'national',
        matchingIngredients: ['Mol go\'shti', 'Piyoz'],
        missingIngredients: ['Limon', 'Kashnich urug\'i', 'Sirka'],
        stepByStepInstructions: [
          "1-qadam: Go'shtni o'rtacha bo'laklarga bo'ling va piyoz, ziravorlar hamda sirka bilan marinadlang.",
          "2-qadam: Marinadlangan go'shtni kamida 2 soat muzlatgichda qoldiring.",
          "3-qadam: Go'shtlarni sixlarga terib, ko'mir cho'g'ida har bir tomonini 10-15 daqiqa davomida pishiring."
        ],
      ),
      RecipeModel(
        id: 'r_mastava',
        title: 'Guruchli Mastava',
        prepTimeMinutes: 45,
        difficulty: 'Oson',
        caloriesApprox: 380,
        recipeType: 'national',
        matchingIngredients: ['Mol go\'shti', 'Piyoz', 'Sabzi', 'Pomidor'],
        missingIngredients: ['Guruch', 'Kartoshka', 'Qatiq'],
        stepByStepInstructions: [
          "1-qadam: Qozonda go'sht, piyoz, sabzi va pomidorni ketma-ketlikda yaxshilab qovuring.",
          "2-qadam: Suv quyib qaynating va kartoshka bo'laklarini soling.",
          "3-qadam: Guruchni yuvib soling va past olovda guruch pishguncha qaynating. Qatiq hamda ko'katlar bilan torting."
        ],
      ),
      RecipeModel(
        id: 'r_dimlama',
        title: 'Vitaminga Boy Dimlama',
        prepTimeMinutes: 50,
        difficulty: 'Oson',
        caloriesApprox: 340,
        recipeType: 'national',
        matchingIngredients: ['Mol go\'shti', 'Sabzi', 'Piyoz', 'Pomidor'],
        missingIngredients: ['Kartoshka', 'Karam', 'Sarimsoqpiyoz'],
        stepByStepInstructions: [
          "1-qadam: Qozon tubiga go'shtni terib chiqing va ustidan ketma-ketlikda piyoz, sabzi, pomidor va kartoshkalarni joylashtiring.",
          "2-qadam: Eng ustiga karam barglarini yopib, sarimsoqpiyoz va ziravorlarni soling.",
          "3-qadam: Qozon qopqog'ini mahkam yopib, past olovda 50 daqiqa davomida o'z suvida dimlang."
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
      RecipeModel(
        id: 'r_hotdog',
        title: 'Klassik Hot-dog',
        prepTimeMinutes: 10,
        difficulty: 'Oson',
        caloriesApprox: 380,
        recipeType: 'fast_food',
        matchingIngredients: ['Bodring', 'Pomidor'],
        missingIngredients: ['Sosiska', 'Bulochka', 'Ketchup', 'Xardal'],
        stepByStepInstructions: [
          "1-qadam: Bulochkani o'rtasidan ochib, pechda yoki tovada qizdirib oling.",
          "2-qadam: Sosiskani suvda qaynatib yoki qovurib bulochka ichiga joylashtiring.",
          "3-qadam: Pomidor, bodring, ketchup va xardal solib torting."
        ],
      ),
      RecipeModel(
        id: 'r_shaurma',
        title: 'Tovuqli Shaurma',
        prepTimeMinutes: 20,
        difficulty: 'Oson',
        caloriesApprox: 450,
        recipeType: 'fast_food',
        matchingIngredients: ['Pomidor', 'Bodring', 'Piyoz'],
        missingIngredients: ['Tovuq go\'shti', 'Lavash noni (Lavaş)', 'Sarimsoqli sous'],
        stepByStepInstructions: [
          "1-qadam: Tovuq go'shtini ziravorlar bilan qovurib, mayda bo'laklarga to'g'rang.",
          "2-qadam: Lavash xamiriga sarimsoqli sous surting, ustidan pomidor, bodring va go'shtni qo'ying.",
          "3-qadam: Shaurmani o'rab, quruq tovada ikki tomonini qizartirib oling."
        ],
      ),
      RecipeModel(
        id: 'r_kartoshka_fri',
        title: 'Klassik Kartoshka Fri',
        prepTimeMinutes: 15,
        difficulty: 'Oson',
        caloriesApprox: 290,
        recipeType: 'fast_food',
        matchingIngredients: [],
        missingIngredients: ['Kartoshka', 'O\'simlik yog\'i', 'Tuz'],
        stepByStepInstructions: [
          "1-qadam: Kartoshkalarni po'stidan tozalab, somoncha shaklida to'g'rang va sovuq suvda yuving.",
          "2-qadam: Qog'oz sochiq yordamida kartoshkalarni yaxshilab quriting.",
          "3-qadam: Qizib turgan ko'p yog'da (frityurda) 5-7 daqiqa davomida qizarguncha qovurib oling."
        ],
      ),
      RecipeModel(
        id: 'r_doner',
        title: 'Turkcha Doner Kabob',
        prepTimeMinutes: 25,
        difficulty: 'O\'rtacha',
        caloriesApprox: 520,
        recipeType: 'fast_food',
        matchingIngredients: ['Mol go\'shti', 'Pomidor', 'Bodring', 'Piyoz'],
        missingIngredients: ['Doner noni yoki pitasi', 'Sarimsoqli sous'],
        stepByStepInstructions: [
          "1-qadam: Mol go'shtini juda yupqa qilib to'g'rang va ziravorlar bilan tovada qovuring.",
          "2-qadam: Pita nonini o'rtasidan ochib, ichiga tayyor go'shtni joylang.",
          "3-qadam: Pomidor, bodring, piyoz halqalari va sarimsoqli sous solib issiqligida torting."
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
      RecipeModel(
        id: 'r_pide',
        title: 'Turkcha Pide',
        prepTimeMinutes: 35,
        difficulty: 'O\'rtacha',
        caloriesApprox: 510,
        recipeType: 'turkish',
        matchingIngredients: ['Mol go\'shti', 'Un', 'Pomidor', 'Piyoz'],
        missingIngredients: ['Qattiq pishloq'],
        stepByStepInstructions: [
          "1-qadam: Xamirdan qayiqcha shakli yasab, o'rtasiga qiymali masalliq soling.",
          "2-qadam: Ustiga qattiq pishloq seping.",
          "3-qadam: 200°C darajali duxovkada 20 daqiqa davomida pishiring."
        ],
      ),
      RecipeModel(
        id: 'r_ezogelin',
        title: 'Turkcha Ezogelin Sho\'rvasi',
        prepTimeMinutes: 30,
        difficulty: 'Oson',
        caloriesApprox: 290,
        recipeType: 'turkish',
        matchingIngredients: ['Sabzi', 'Piyoz'],
        missingIngredients: ['Qizil yasmiq', 'Bulgur', 'Guruch', 'Yalpiz (Nane)'],
        stepByStepInstructions: [
          "1-qadam: Qozonda piyoz va mayda to'g'ralgan sabzini qovuring.",
          "2-qadam: Yasmiq, bulgur, guruch va suv solib barchasi yumshaguncha qaynating.",
          "3-qadam: Alohida idishda sariyog', tomat pastasi va yalpizni qizdirib, sho'rvaga qo'shing."
        ],
      ),
      RecipeModel(
        id: 'r_adana_kebap',
        title: 'Turkcha Adana Kabob',
        prepTimeMinutes: 30,
        difficulty: 'O\'rtacha',
        caloriesApprox: 580,
        recipeType: 'turkish',
        matchingIngredients: ['Mol go\'shti', 'Piyoz'],
        missingIngredients: ['Qizil bulg\'or qalampiri', 'Zira', 'Sumax'],
        stepByStepInstructions: [
          "1-qadam: Qiyma go'shtga mayda to'g'ralgan piyoz, qizil bulg'or qalampiri va ziravorlarni qo'shib yaxshilab qoring.",
          "2-qadam: Qiymani sixlarga uzunchoq shaklda yopishtirib chiqing va muzlatgichda 30 daqiqa tindiring.",
          "3-qadam: Sixlarni ko'mirda yoki duxovka panjarasida pishirib, piyoz va sumax bilan torting."
        ],
      ),
      RecipeModel(
        id: 'r_kofte',
        title: 'Turkcha Ko\'fte (Izgara Köfte)',
        prepTimeMinutes: 20,
        difficulty: 'Oson',
        caloriesApprox: 410,
        recipeType: 'turkish',
        matchingIngredients: ['Mol go\'shti', 'Piyoz', 'Tuxum', 'Ko\'katlar'],
        missingIngredients: ['Non talqoni', 'Sarimsoqpiyoz'],
        stepByStepInstructions: [
          "1-qadam: Go'sht qiymasiga qirqilgan piyoz, tuxum, non talqoni, sarimsoqpiyoz va ko'katlarni solib aralashtiring.",
          "2-qadam: Qiymadan kichik yassi yumaloq shakllar yasab oling.",
          "3-qadam: Tova yoki grilda har bir tomonini 4-5 daqiqa davomida chiroyli qizarguncha pishiring."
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
      RecipeModel(
        id: 'r_carbonara',
        title: 'Spagetti Karbonara',
        prepTimeMinutes: 20,
        difficulty: 'O\'rtacha',
        caloriesApprox: 610,
        recipeType: 'european',
        matchingIngredients: ['Tuxum', 'Un'],
        missingIngredients: ['Dudlangan go\'sht (Bekon)', 'Parmesano pishlog\'i', 'Qaymoq'],
        stepByStepInstructions: [
          "1-qadam: Spagetti makaronini qaynab turgan suvda pishirib oling.",
          "2-qadam: Idishda tuxum sarig'ini maydalangan pishloq bilan aralashtiring.",
          "3-qadam: Dudlangan go'shtni qovurib, tayyor makaron va tuxumli sous bilan tezda aralashtiring."
        ],
      ),
      RecipeModel(
        id: 'r_mushroom_soup',
        title: 'Qo\'ziqorinli Krem Sho\'rva',
        prepTimeMinutes: 25,
        difficulty: 'Oson',
        caloriesApprox: 320,
        recipeType: 'european',
        matchingIngredients: ['Piyoz', 'Un'],
        missingIngredients: ['Qo\'ziqorin (Shampinyon)', 'Qaymoq', 'Sariyog\''],
        stepByStepInstructions: [
          "1-qadam: Piyoz va to'g'ralgan qo'ziqorinlarni sariyog'da suvini tortguncha qovuring.",
          "2-qadam: Ozgina un solib qovuring, so'ngra bulon yoki suv solib 10 daqiqa qaynating.",
          "3-qadam: Sho'rvani blenderda ezib, qaymoq quying va past olovda yana 2 daqiqa qizdiring."
        ],
      ),
      RecipeModel(
        id: 'r_ratatuy',
        title: 'Fransuzcha Ratatuy',
        prepTimeMinutes: 40,
        difficulty: 'O\'rtacha',
        caloriesApprox: 210,
        recipeType: 'european',
        matchingIngredients: ['Pomidor', 'Piyoz'],
        missingIngredients: ['Baqlajon', 'Kabachki', 'Bulg\'or qalampiri', 'Zaytun yog\'i'],
        stepByStepInstructions: [
          "1-qadam: Baqlajon, kabachki va pomidorlarni bir xil yupqa halqa shaklida to'g'rang.",
          "2-qadam: Qolip tubiga pomidor, piyoz va sarimsoqpiyozdan tayyorlangan sousni quying.",
          "3-qadam: Sabzavot halqalarini ketma-ketlikda terib chiqib, ustidan zaytun yog'i va ziravorlar seping, so'ng pechda 40 daqiqa pishiring."
        ],
      ),
      RecipeModel(
        id: 'r_greek_salad',
        title: 'Gretsiya Salati',
        prepTimeMinutes: 10,
        difficulty: 'Oson',
        caloriesApprox: 190,
        recipeType: 'european',
        matchingIngredients: ['Pomidor', 'Bodring', 'Piyoz'],
        missingIngredients: ['Feta pishlog\'i', 'Zaytun mevalari', 'Zaytun yog\'i'],
        stepByStepInstructions: [
          "1-qadam: Pomidor, bodring va feta pishlog'ini yirik to'rtburchak shaklda to'g'rang.",
          "2-qadam: Piyozni yarim halqa shaklida to'g'rab, zaytun mevalari bilan birga soling.",
          "3-qadam: Salat ustiga zaytun yog'i, limon sharbati va oregano ziravorini seping."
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
      RecipeModel(
        id: 'r_frittata',
        title: 'Muzlatgich Frittatasi',
        prepTimeMinutes: 15,
        difficulty: 'Oson',
        caloriesApprox: 240,
        recipeType: 'zero_waste',
        matchingIngredients: ['Tuxum', 'Pomidor', 'Ko\'katlar'],
        missingIngredients: ['Har qanday qolgan sabzavotlar'],
        stepByStepInstructions: [
          "1-qadam: Muzlatgichdagi har qanday pishgan yoki xom sabzavotlarni to'g'rab, tovada qizdirib oling.",
          "2-qadam: Tuxumlarni atalab, sabzavotlar ustidan quying.",
          "3-qadam: Past olovda qopqog'ini yopib, 10 daqiqa yoki pechda pishirib oling."
        ],
      ),
      RecipeModel(
        id: 'r_bread_pudding',
        title: 'Pechda Qotgan Nonli Puding',
        prepTimeMinutes: 20,
        difficulty: 'Oson',
        caloriesApprox: 310,
        recipeType: 'zero_waste',
        matchingIngredients: ['Tuxum', 'Sut'],
        missingIngredients: ['Qotgan non', 'Shakar', 'Mayiz (ixtiyoriy)'],
        stepByStepInstructions: [
          "1-qadam: Qotgan nonni mayda bo'laklarga bo'lib, yog'langan qolipga tering.",
          "2-qadam: Tuxum, sut va shakarni birga atalab, nonlarning ustidan quying va 10 daqiqa iviting.",
          "3-qadam: 180°C duxovkada nonlar qizarib, sutli aralashma pishguncha 20 daqiqa pishiring."
        ],
      ),
      RecipeModel(
        id: 'r_suhariki',
        title: 'Sarimsoqli Non Suhariklari',
        prepTimeMinutes: 10,
        difficulty: 'Oson',
        caloriesApprox: 150,
        recipeType: 'zero_waste',
        matchingIngredients: [],
        missingIngredients: ['Qotgan non', 'Sarimsoqpiyoz', 'O\'simlik yog\'i'],
        stepByStepInstructions: [
          "1-qadam: Qotgan nonlarni mayda kubik yoki somoncha shaklida to'g'rang.",
          "2-qadam: Idishda maydalangan sarimsoqpiyoz, tuz va o'simlik yog'ini aralashtirib, nonlar bilan to'liq qorishtiring.",
          "3-qadam: Pechda 180°C darajada 8-10 daqiqa davomida qarsildoq bo'lguncha quriting."
        ],
      ),
      RecipeModel(
        id: 'r_vegetable_broth',
        title: 'Muzlatgich Qoldiqlari Sabzavot Buloni',
        prepTimeMinutes: 45,
        difficulty: 'Oson',
        caloriesApprox: 90,
        recipeType: 'zero_waste',
        matchingIngredients: ['Sabzi', 'Piyoz', 'Ko\'katlar'],
        missingIngredients: ['Sabzavot po\'stlari yoki qoldiqlari', 'Murch'],
        stepByStepInstructions: [
          "1-qadam: Oshxonada qolgan toza sabzavot bo'laklari (sabzi, piyoz po'choqlari, selderey va ko'kat poyalari)ni yig'ing.",
          "2-qadam: Ularni katta idishga solib, ustidan suv quying va qaynatishga qo'ying.",
          "3-qadam: Past olovda 40 daqiqa qaynating, so'ngra elakdan o'tkazib, sho'rvalar uchun tayyor bulon sifatida muzlatgichda saqlang."
        ],
      ),
    ];
  }
}
