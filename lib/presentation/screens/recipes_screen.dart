import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/recipe_model.dart';
import '../providers/pantry_provider.dart';
import '../providers/recipe_provider.dart';
import '../widgets/ios_card.dart';
import 'recipe_detail_screen.dart';

class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key});

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  String _selectedCategory = 'all';

  final List<Map<String, String>> _recipeCategories = [
    {'key': 'all', 'label': 'Barchasi ✨'},
    {'key': 'national', 'label': '🇺🇿 Milliy taomlar'},
    {'key': 'fast_food', 'label': '🍔 Fast Food'},
    {'key': 'turkish', 'label': '🇹🇷 Turkcha taomlar'},
    {'key': 'european', 'label': '🍝 Yevropa taomlari'},
    {'key': 'zero_waste', 'label': '🌱 Isrofsiz (Zero-Waste)'},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final recipeProvider = Provider.of<RecipeProvider>(context, listen: false);
      if (recipeProvider.recipes.isEmpty) {
        _generateRecipes();
      }
    });
  }

  Future<void> _generateRecipes() async {
    final pantryProvider = Provider.of<PantryProvider>(context, listen: false);
    final recipeProvider = Provider.of<RecipeProvider>(context, listen: false);
    await recipeProvider.generateRecipes(pantryProvider.allItems);
  }

  @override
  Widget build(BuildContext context) {
    final recipeProvider = Provider.of<RecipeProvider>(context);
    final pantryProvider = Provider.of<PantryProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final filteredRecipes = recipeProvider.recipes.where((r) {
      if (_selectedCategory == 'all') return true;
      return r.recipeType.toLowerCase() == _selectedCategory.toLowerCase();
    }).toList();

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Title Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Bugun Nima Ovqat?',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'AI Taom Generatori',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                          ),
                        ),
                      ],
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: recipeProvider.isGenerating ? null : _generateRecipes,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            )
                          ],
                        ),
                        child: const Row(
                          children: [
                            Icon(CupertinoIcons.sparkles, color: Colors.white, size: 16),
                            SizedBox(width: 6),
                            Text(
                              'Yangilash',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Ingredients count subtitle
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Text(
                  'Muzlatgichingizdagi ${pantryProvider.allItems.length} ta masalliq asosida saralangan taomlar:',
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
              ),
            ),

            // Horizontal Cuisine Categories Picker
            SliverToBoxAdapter(
              child: SizedBox(
                height: 46,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: _recipeCategories.length,
                  itemBuilder: (context, index) {
                    final cat = _recipeCategories[index];
                    final isSel = _selectedCategory == cat['key'];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilterChip(
                        label: Text(cat['label']!),
                        selected: isSel,
                        onSelected: (val) {
                          setState(() => _selectedCategory = cat['key']!);
                        },
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: isSel ? Colors.white : (isDark ? Colors.white : Colors.black),
                          fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 8)),

            // Loading / Recipes List
            recipeProvider.isGenerating
                ? const SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CupertinoActivityIndicator(radius: 18),
                          SizedBox(height: 16),
                          Text(
                            'Gemini AI retseptlar yaratmoqda...',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : filteredRecipes.isEmpty
                    ? SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Text(
                            'Ushbu kategoriyada taomlar topilmadi',
                            style: TextStyle(
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                            ),
                          ),
                        ),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final recipe = filteredRecipes[index];
                            return _buildRecipeCard(context, recipe, isDark);
                          },
                          childCount: filteredRecipes.length,
                        ),
                      ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecipeCard(BuildContext context, RecipeModel recipe, bool isDark) {
    Color typeBg;
    Color typeText;

    switch (recipe.recipeType.toLowerCase()) {
      case 'national':
        typeBg = const Color(0xFFFEF3C7);
        typeText = const Color(0xFFB45309);
        break;
      case 'fast_food':
        typeBg = const Color(0xFFFFEDD5);
        typeText = const Color(0xFFC2410C);
        break;
      case 'turkish':
        typeBg = const Color(0xFFFEE2E2);
        typeText = const Color(0xFFB91C1C);
        break;
      case 'european':
        typeBg = const Color(0xFFE0F2FE);
        typeText = const Color(0xFF0369A1);
        break;
      case 'zero_waste':
        typeBg = const Color(0xFFDCFCE7);
        typeText = const Color(0xFF15803D);
        break;
      default:
        typeBg = const Color(0xFFF3F4F6);
        typeText = const Color(0xFF374151);
    }

    return IosCard(
      onTap: () {
        Navigator.of(context).push(
          CupertinoPageRoute(
            builder: (context) => RecipeDetailScreen(recipe: recipe),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: typeBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  recipe.recipeTypeUzbek,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: typeText,
                  ),
                ),
              ),
              Row(
                children: [
                  const Icon(CupertinoIcons.flame, size: 14, color: AppColors.useSoonAmber),
                  const SizedBox(width: 4),
                  Text(
                    '${recipe.caloriesApprox} kkal',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                recipe.recipeEmoji,
                style: const TextStyle(fontSize: 36),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(CupertinoIcons.time, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          '${recipe.prepTimeMinutes} daqiqa',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Icon(CupertinoIcons.chart_bar, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          recipe.difficulty,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(CupertinoIcons.chevron_right, color: Colors.grey, size: 18),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 8),

          // Matching ingredients wrap
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: recipe.matchingIngredients.map((ing) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '✓ $ing',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white70 : Colors.black87,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
