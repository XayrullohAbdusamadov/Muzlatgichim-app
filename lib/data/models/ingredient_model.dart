import 'dart:convert';

enum FreshnessStatus {
  fresh, // > 3 days
  useSoon, // 1-2 days
  urgent // <= 0 days or today
}

class IngredientModel {
  final String id;
  final String name;
  final String category; // vegetable | meat | dairy | fruit | condiment | other
  final double quantity;
  final String unit; // dona, kg, liter, gramm, etc.
  final DateTime expirationDate;
  final DateTime addedDate;

  IngredientModel({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.expirationDate,
    required this.addedDate,
  });

  int get daysLeft {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expDate = DateTime(expirationDate.year, expirationDate.month, expirationDate.day);
    return expDate.difference(today).inDays;
  }

  FreshnessStatus get freshnessStatus {
    final days = daysLeft;
    if (days > 3) {
      return FreshnessStatus.fresh;
    } else if (days >= 1) {
      return FreshnessStatus.useSoon;
    } else {
      return FreshnessStatus.urgent;
    }
  }

  String get categoryDisplayNameUzbek {
    switch (category.toLowerCase()) {
      case 'vegetable':
        return 'Sabzavotlar';
      case 'meat':
        return "Go'sht mahsulotlari";
      case 'dairy':
        return 'Sut mahsulotlari';
      case 'fruit':
        return 'Mevalar';
      case 'condiment':
        return 'Ziravorlar';
      default:
        return 'Boshqalar';
    }
  }

  String get categoryEmoji {
    switch (category.toLowerCase()) {
      case 'vegetable':
        return '🥦';
      case 'meat':
        return '🥩';
      case 'dairy':
        return '🥛';
      case 'fruit':
        return '🍎';
      case 'condiment':
        return '🧂';
      default:
        return '📦';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'quantity': quantity,
      'unit': unit,
      'expirationDate': expirationDate.toIso8601String(),
      'addedDate': addedDate.toIso8601String(),
    };
  }

  factory IngredientModel.fromMap(Map<String, dynamic> map) {
    return IngredientModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      category: map['category'] ?? 'other',
      quantity: (map['quantity'] as num?)?.toDouble() ?? 1.0,
      unit: map['unit'] ?? 'dona',
      expirationDate: map['expirationDate'] != null
          ? DateTime.parse(map['expirationDate'])
          : DateTime.now().add(const Duration(days: 5)),
      addedDate: map['addedDate'] != null
          ? DateTime.parse(map['addedDate'])
          : DateTime.now(),
    );
  }

  String toJson() => json.encode(toMap());

  factory IngredientModel.fromJson(String source) =>
      IngredientModel.fromMap(json.decode(source));

  IngredientModel copyWith({
    String? id,
    String? name,
    String? category,
    double? quantity,
    String? unit,
    DateTime? expirationDate,
    DateTime? addedDate,
  }) {
    return IngredientModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      expirationDate: expirationDate ?? this.expirationDate,
      addedDate: addedDate ?? this.addedDate,
    );
  }
}
