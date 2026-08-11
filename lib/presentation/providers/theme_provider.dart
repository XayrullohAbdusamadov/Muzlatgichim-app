import 'package:flutter/material.dart';
import '../../core/services/storage_service.dart';

class ThemeProvider extends ChangeNotifier {
  final StorageService storageService;
  late bool _isDarkMode;

  ThemeProvider(this.storageService) {
    _isDarkMode = storageService.isDarkMode();
  }

  bool get isDarkMode => _isDarkMode;

  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;

  void toggleTheme() {
    _isDarkMode = !_isDarkMode;
    storageService.setDarkMode(_isDarkMode);
    notifyListeners();
  }
}
