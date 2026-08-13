import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/notification_service.dart';
import '../providers/theme_provider.dart';
import '../providers/pantry_provider.dart';
import '../widgets/ios_card.dart';
import '../widgets/creator_footer.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showTestNotificationAlert(BuildContext context) {
    NotificationService.showNotification(
      id: 999,
      title: '🔔 Muzlatgichim Test Bildirishnomasi',
      body: 'Muzlatgich saqlash muddati radar tizimi faol va ishlamoqda!',
    );

    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(CupertinoIcons.bell_fill, color: AppColors.primary, size: 22),
            SizedBox(width: 8),
            Text('Bildirishnoma Sinovi'),
          ],
        ),
        content: const Padding(
          padding: EdgeInsets.only(top: 10.0),
          child: Text(
            '🔔 Bildirishnomalar tizimi muvaffaqiyatli ishlamoqda!\n\nMahsulotlar saqlash muddati 2 kun qolganda ilova sizga eslatma yuboradi.',
            textAlign: TextAlign.center,
          ),
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('Tushunarli', style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  void _showResetConfirmDialog(BuildContext context, PantryProvider pantryProvider) {
    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Dastlabki mahsulotlarni tiklash'),
        message: const Text('Haqiqatan ham muzlatgichdagi barcha mahsulotlarni dastlabki holatiga qaytarmoqchimisiz?'),
        actions: [
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () async {
              await pantryProvider.resetToDefault();
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Muzlatgich dastlabki holatga qaytarildi! 🧊'),
                    backgroundColor: AppColors.primary,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                );
              }
            },
            child: const Text('Ha, tiklash'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Bekor qilish'),
        ),
      ),
    );
  }

  void _showClearConfirmDialog(BuildContext context, PantryProvider pantryProvider) {
    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Muzlatgich tozalash'),
        message: const Text('Haqiqatan ham muzlatgichdagi barcha mahsulotlarni o\'chirmoqchimisiz? Buni ortga qaytarib bo\'lmaydi.'),
        actions: [
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () async {
              await pantryProvider.clearAll();
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Muzlatgich tozalab bo\'shatildi! 🧹'),
                    backgroundColor: AppColors.primary,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                );
              }
            },
            child: const Text('Ha, hammasini o\'chirish'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Bekor qilish'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final pantryProvider = Provider.of<PantryProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title Header
              const Text(
                'Tizim Sozlamalari',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Sozlamalar & Haqida',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 16),

              // SOLID LOGO BADGE HEADER (No gradients as requested)
              IosCard(
                margin: EdgeInsets.zero,
                backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                child: Row(
                  children: [
                    // Solid Color Logo Box (No Gradient)
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: AppColors.primary, // Solid Emerald Green
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.kitchen_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Muzlatgichim',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'v1.0.0',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Aqlli Muzlatgich & AI Taomlar',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // DYNAMIC THEME SWITCH CARD (Working Tap Handler)
              GestureDetector(
                onTap: themeProvider.toggleTheme,
                child: IosCard(
                  margin: EdgeInsets.zero,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF334155) : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              themeProvider.isDarkMode
                                  ? CupertinoIcons.moon_fill
                                  : CupertinoIcons.sun_max_fill,
                              color: themeProvider.isDarkMode
                                  ? const Color(0xFFA7F3D0)
                                  : AppColors.useSoonAmber,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Text(
                            themeProvider.isDarkMode
                                ? 'Tungi rejim 🌙'
                                : 'Kunduzi rejim ☀️',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      CupertinoSwitch(
                        value: themeProvider.isDarkMode,
                        activeTrackColor: AppColors.primary,
                        onChanged: (_) => themeProvider.toggleTheme(),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ACTIONS CARD (Fully Working Tap Handlers)
              IosCard(
                margin: EdgeInsets.zero,
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                child: Column(
                  children: [
                    // Test Notifications Button
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _showTestNotificationAlert(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(CupertinoIcons.bell_fill, color: AppColors.primary, size: 20),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Bildirishnomalarni sinab ko\'rish',
                                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Radar eslatmalarini sinash',
                                    style: TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(CupertinoIcons.chevron_right, size: 16, color: Colors.grey),
                          ],
                        ),
                      ),
                    ),

                    const Divider(height: 1),

                    // Reset Data Button
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _showResetConfirmDialog(context, pantryProvider),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(CupertinoIcons.arrow_counterclockwise, color: AppColors.useSoonAmber, size: 20),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Dastlabki mahsulotlarni tiklash',
                                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Namuna bazani qayta tiklash',
                                    style: TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(CupertinoIcons.chevron_right, size: 16, color: Colors.grey),
                          ],
                        ),
                      ),
                    ),

                    const Divider(height: 1),

                    // Clear Refrigerator Button
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _showClearConfirmDialog(context, pantryProvider),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(CupertinoIcons.trash, color: AppColors.urgentRose, size: 20),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Muzlatgich tozalash',
                                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.urgentRose),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Barcha mahsulotlarni o\'chirish',
                                    style: TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(CupertinoIcons.chevron_right, size: 16, color: Colors.grey),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Creator Footer Section (Sole location for Telegram creator link)
              const CreatorFooter(),

              const SizedBox(height: 12),
              Center(
                child: Text(
                  'Muzlatgichim v1.0.0 • O\'zbekiston',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
