import 'package:flutter/material.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/notification_service.dart';
import '../../data/models/ingredient_model.dart';

class PantryProvider extends ChangeNotifier {
  final StorageService storageService;
  List<IngredientModel> _items = [];
  String _searchQuery = '';
  String _selectedCategory = 'all'; // 'all', 'vegetable', 'meat', 'dairy', 'fruit', 'condiment', 'other'
  String _freshnessFilter = 'all'; // 'all', 'urgent', 'use_soon', 'fresh'
  String? _wasteAlert;

  PantryProvider(this.storageService) {
    loadPantry();
  }

  List<IngredientModel> get allItems => _items;

  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  String get freshnessFilter => _freshnessFilter;
  String? get wasteAlert => _wasteAlert;

  void setWasteAlert(String? alert) {
    _wasteAlert = alert;
    notifyListeners();
  }

  void loadPantry() {
    _items = storageService.getPantryItems();
    _checkExpirationAlerts();
    notifyListeners();
  }

  List<IngredientModel> get filteredItems {
    return _items.where((item) {
      final matchesSearch = item.name.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCategory = _selectedCategory == 'all' ||
          item.category.toLowerCase() == _selectedCategory.toLowerCase();

      bool matchesFreshness = true;
      if (_freshnessFilter == 'urgent') {
        matchesFreshness = item.freshnessStatus == FreshnessStatus.urgent;
      } else if (_freshnessFilter == 'use_soon') {
        matchesFreshness = item.freshnessStatus == FreshnessStatus.useSoon;
      } else if (_freshnessFilter == 'fresh') {
        matchesFreshness = item.freshnessStatus == FreshnessStatus.fresh;
      }

      return matchesSearch && matchesCategory && matchesFreshness;
    }).toList();
  }

  int get urgentCount => _items.where((e) => e.freshnessStatus == FreshnessStatus.urgent).length;
  int get useSoonCount => _items.where((e) => e.freshnessStatus == FreshnessStatus.useSoon).length;
  int get freshCount => _items.where((e) => e.freshnessStatus == FreshnessStatus.fresh).length;

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategory(String cat) {
    _selectedCategory = cat;
    notifyListeners();
  }

  void setFreshnessFilter(String filter) {
    _freshnessFilter = filter;
    notifyListeners();
  }

  Future<void> addIngredient(IngredientModel item) async {
    _items.insert(0, item);
    await storageService.savePantryItems(_items);
    _checkExpirationAlerts();
    notifyListeners();
  }

  Future<void> addIngredientsBatch(List<IngredientModel> newItems) async {
    for (var newItem in newItems) {
      // Check if item already exists by name, update expiration date or append
      final existingIndex = _items.indexWhere(
          (e) => e.name.toLowerCase() == newItem.name.toLowerCase());
      if (existingIndex != -1) {
        _items[existingIndex] = newItem;
      } else {
        _items.insert(0, newItem);
      }
    }
    await storageService.savePantryItems(_items);
    _checkExpirationAlerts();
    notifyListeners();
  }

  Future<void> updateIngredient(IngredientModel item) async {
    final index = _items.indexWhere((e) => e.id == item.id);
    if (index != -1) {
      _items[index] = item;
      await storageService.savePantryItems(_items);
      _checkExpirationAlerts();
      notifyListeners();
    }
  }

  Future<void> deleteIngredient(String id) async {
    _items.removeWhere((e) => e.id == id);
    await storageService.savePantryItems(_items);
    notifyListeners();
  }

  Future<void> resetToDefault() async {
    _items = await storageService.resetPantryToDefault();
    _checkExpirationAlerts();
    notifyListeners();
  }

  Future<void> clearAll() async {
    _items = await storageService.clearAllPantryItems();
    _checkExpirationAlerts();
    notifyListeners();
  }

  void _checkExpirationAlerts() {
    NotificationService.checkAndNotifyExpiringItems(_items);
  }
}
