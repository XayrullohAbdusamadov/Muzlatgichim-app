import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../widgets/responsive_phone_frame.dart';
import 'home_screen.dart';
import 'scan_screen.dart';
import 'recipes_screen.dart';
import 'settings_screen.dart';

class MainTabScreen extends StatefulWidget {
  const MainTabScreen({super.key});

  @override
  State<MainTabScreen> createState() => _MainTabScreenState();
}

class _MainTabScreenState extends State<MainTabScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    HomeScreen(),
    ScanScreen(),
    RecipesScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ResponsivePhoneFrame(
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : AppColors.cardLight,
            border: Border(
              top: BorderSide(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
                width: 0.5,
              ),
            ),
          ),
          child: CupertinoTabBar(
            currentIndex: _currentIndex,
            activeColor: AppColors.primary,
            inactiveColor: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            backgroundColor: Colors.transparent,
            onTap: (index) {
              setState(() => _currentIndex = index);
            },
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.kitchen_rounded, size: 24),
                label: 'Muzlatgich',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.qr_code_scanner_rounded, size: 24),
                label: 'AI Skaner',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.restaurant_rounded, size: 24),
                label: 'Retseptlar',
              ),
              BottomNavigationBarItem(
                icon: Icon(CupertinoIcons.gear_alt_fill, size: 22),
                label: 'Sozlamalar',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
