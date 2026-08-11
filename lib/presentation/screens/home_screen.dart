import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../providers/pantry_provider.dart';
import '../widgets/ios_card.dart';
import '../widgets/expiration_badge.dart';
import '../widgets/add_ingredient_dialog.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pantryProvider = Provider.of<PantryProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final categories = [
      {'key': 'all', 'label': 'Barchasi ✨'},
      {'key': 'vegetable', 'label': 'Sabzavotlar 🥦'},
      {'key': 'meat', 'label': 'Go\'sht 🥩'},
      {'key': 'dairy', 'label': 'Sut 🥛'},
      {'key': 'fruit', 'label': 'Mevalar 🍎'},
      {'key': 'condiment', 'label': 'Ziravorlar 🧂'},
    ];

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Header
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
                          'Aqlli Oziq-Ovqat Radari',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Muzlatgichim ❄️',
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
                      onPressed: () async {
                        final newItem = await AddIngredientModal.show(context);
                        if (newItem != null) {
                          pantryProvider.addIngredient(newItem);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(10),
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
                        child: const Icon(
                          CupertinoIcons.add,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Expiration Radar Stats Summary Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    _buildStatCard(
                      context,
                      title: 'Shoshilinch',
                      count: pantryProvider.urgentCount,
                      color: AppColors.urgentRose,
                      icon: CupertinoIcons.exclamationmark_triangle_fill,
                      onTap: () => pantryProvider.setFreshnessFilter(
                        pantryProvider.freshnessFilter == 'urgent' ? 'all' : 'urgent',
                      ),
                      isSelected: pantryProvider.freshnessFilter == 'urgent',
                    ),
                    const SizedBox(width: 10),
                    _buildStatCard(
                      context,
                      title: 'Tezroq',
                      count: pantryProvider.useSoonCount,
                      color: AppColors.useSoonAmber,
                      icon: CupertinoIcons.clock_fill,
                      onTap: () => pantryProvider.setFreshnessFilter(
                        pantryProvider.freshnessFilter == 'use_soon' ? 'all' : 'use_soon',
                      ),
                      isSelected: pantryProvider.freshnessFilter == 'use_soon',
                    ),
                    const SizedBox(width: 10),
                    _buildStatCard(
                      context,
                      title: 'Yangi',
                      count: pantryProvider.freshCount,
                      color: AppColors.freshGreen,
                      icon: CupertinoIcons.checkmark_seal_fill,
                      onTap: () => pantryProvider.setFreshnessFilter(
                        pantryProvider.freshnessFilter == 'fresh' ? 'all' : 'fresh',
                      ),
                      isSelected: pantryProvider.freshnessFilter == 'fresh',
                    ),
                  ],
                ),
              ),
            ),

            // Waste Alert Banner (if urgent items exist or set by AI)
            if (pantryProvider.urgentCount > 0 || pantryProvider.wasteAlert != null)
              SliverToBoxAdapter(
                child: IosCard(
                  backgroundColor: const Color(0xFFFFF7ED),
                  border: Border.all(color: const Color(0xFFFDBA74)),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEDD5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          CupertinoIcons.lightbulb_fill,
                          color: Color(0xFFEA580C),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          pantryProvider.wasteAlert ??
                              'Muddati tugayotgan ${pantryProvider.urgentCount} ta mahsulot bor! Ularni isrof qilmaslik uchun bugun pishiring.',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF9A3412),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Search Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: CupertinoSearchTextField(
                  placeholder: 'Mahsulot qidirish (Sut, Bodring...)...',
                  onChanged: pantryProvider.setSearchQuery,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ),
            ),

            // Horizontal Categories Scroll
            SliverToBoxAdapter(
              child: SizedBox(
                height: 44,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    final isSel = pantryProvider.selectedCategory == cat['key'];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilterChip(
                        label: Text(cat['label']!),
                        selected: isSel,
                        onSelected: (val) {
                          pantryProvider.setSelectedCategory(cat['key']!);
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

            // Pantry Items List
            pantryProvider.filteredItems.isEmpty
                ? SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            '🧊',
                            style: TextStyle(fontSize: 48),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Mahsulotlar topilmadi',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Muzlatgichingizga yangi mahsulot qo\'shing yoki skanerlang',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final item = pantryProvider.filteredItems[index];
                        return Dismissible(
                          key: Key(item.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.urgentRose,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(
                              CupertinoIcons.trash,
                              color: Colors.white,
                            ),
                          ),
                          onDismissed: (_) {
                            pantryProvider.deleteIngredient(item.id);
                          },
                          child: IosCard(
                            onTap: () async {
                              final updated = await AddIngredientModal.show(
                                context,
                                initialItem: item,
                              );
                              if (updated != null) {
                                pantryProvider.updateIngredient(updated);
                              }
                            },
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF334155)
                                        : const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Center(
                                    child: Text(
                                      item.categoryEmoji,
                                      style: const TextStyle(fontSize: 24),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Text(
                                            '${item.quantity} ${item.unit}',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: isDark
                                                  ? AppColors.textSecondaryDark
                                                  : AppColors.textSecondaryLight,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            '• ${item.categoryDisplayNameUzbek}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: isDark
                                                  ? AppColors.textSecondaryDark
                                                  : AppColors.textSecondaryLight,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                ExpirationBadge(ingredient: item),
                              ],
                            ),
                          ),
                        );
                      },
                      childCount: pantryProvider.filteredItems.length,
                    ),
                  ),

            const SliverToBoxAdapter(
              child: SizedBox(height: 24),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required int count,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
    required bool isSelected,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          decoration: BoxDecoration(
            color: isSelected ? color : color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? color : color.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 14,
                    color: isSelected ? Colors.white : color,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
