import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_colors.dart';
import 'core/services/storage_service.dart';
import 'core/services/notification_service.dart';
import 'presentation/providers/theme_provider.dart';
import 'presentation/providers/pantry_provider.dart';
import 'presentation/providers/recipe_provider.dart';
import 'presentation/screens/main_tab_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Storage & Notification Services
  final storageService = await StorageService.init();
  await NotificationService.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider(storageService)),
        ChangeNotifierProvider(create: (_) => PantryProvider(storageService)),
        ChangeNotifierProvider(create: (_) => RecipeProvider(storageService)),
      ],
      child: const MuzlatgichimApp(),
    ),
  );
}

class MuzlatgichimApp extends StatelessWidget {
  const MuzlatgichimApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp(
      title: 'Muzlatgichim — Aqlli Muzlatgich',
      debugShowCheckedModeBanner: false,
      themeMode: themeProvider.themeMode,
      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: AppColors.primary,
        scaffoldBackgroundColor: AppColors.bgLight,
        colorScheme: const ColorScheme.light(
          primary: AppColors.primary,
          secondary: AppColors.useSoonAmber,
          surface: AppColors.cardLight,
          error: AppColors.urgentRose,
        ),
        textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: AppColors.primary,
        scaffoldBackgroundColor: AppColors.bgDark,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.primary,
          secondary: AppColors.useSoonAmber,
          surface: AppColors.cardDark,
          error: AppColors.urgentRose,
        ),
        textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
        useMaterial3: true,
      ),
      home: const MainTabScreen(),
    );
  }
}
