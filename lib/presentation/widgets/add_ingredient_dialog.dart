import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/ingredient_model.dart';

class AddIngredientModal extends StatefulWidget {
  final IngredientModel? initialItem;

  const AddIngredientModal({super.key, this.initialItem});

  static Future<IngredientModel?> show(BuildContext context, {IngredientModel? initialItem}) {
    return showCupertinoModalPopup<IngredientModel>(
      context: context,
      builder: (context) => Scaffold(
        backgroundColor: Colors.transparent,
        body: Align(
          alignment: Alignment.bottomCenter,
          child: AddIngredientModal(initialItem: initialItem),
        ),
      ),
    );
  }

  @override
  State<AddIngredientModal> createState() => _AddIngredientModalState();
}

class _AddIngredientModalState extends State<AddIngredientModal> {
  late TextEditingController _nameController;
  late TextEditingController _quantityController;
  late String _category;
  late String _unit;
  late DateTime _expirationDate;

  final List<Map<String, String>> _categories = [
    {'key': 'vegetable', 'label': 'Sabzavotlar 🥦'},
    {'key': 'meat', 'label': 'Go\'sht 🥩'},
    {'key': 'dairy', 'label': 'Sut 🥛'},
    {'key': 'fruit', 'label': 'Mevalar 🍎'},
    {'key': 'condiment', 'label': 'Ziravorlar 🧂'},
    {'key': 'other', 'label': 'Boshqa 📦'},
  ];

  final List<String> _units = ['dona', 'kg', 'liter', 'gramm', 'tuta', 'quti'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialItem?.name ?? '');
    _quantityController = TextEditingController(
        text: widget.initialItem?.quantity.toString() ?? '1');
    _category = widget.initialItem?.category ?? 'vegetable';
    _unit = widget.initialItem?.unit ?? 'dona';
    _expirationDate = widget.initialItem?.expirationDate ??
        DateTime.now().add(const Duration(days: 3));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final qty = double.tryParse(_quantityController.text.trim()) ?? 1.0;

    final item = IngredientModel(
      id: widget.initialItem?.id ?? 'item_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      category: _category,
      quantity: qty,
      unit: _unit,
      expirationDate: _expirationDate,
      addedDate: widget.initialItem?.addedDate ?? DateTime.now(),
    );

    Navigator.of(context).pop(item);
  }

  void _showIosDatePicker() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => Scaffold(
        backgroundColor: Colors.transparent,
        body: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            height: 280,
            color: isDark ? AppColors.cardDark : Colors.white,
            child: Column(
              children: [
                Container(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Sanani tanlang',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Tayyor', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: _expirationDate,
                    minimumDate: DateTime.now().subtract(const Duration(days: 30)),
                    maximumDate: DateTime.now().add(const Duration(days: 365)),
                    onDateTimeChanged: (DateTime newDate) {
                      setState(() => _expirationDate = newDate);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.cardDark : Colors.white;
    final textStyle = TextStyle(
      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
    );

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        top: 20,
        left: 20,
        right: 20,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.initialItem == null
                      ? 'Yangi mahsulot qo\'shish'
                      : 'Mahsulotni tahrirlash',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Icon(CupertinoIcons.xmark_circle_fill, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Name Input
            const Text(
              'Mahsulot nomi',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            CupertinoTextField(
              controller: _nameController,
              placeholder: 'Masalan: Bodring, Tuxum, Sut...',
              style: textStyle,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(height: 14),

            // Category Picker (Custom iOS Pills - No Material dependencies)
            const Text(
              'Kategoriya',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categories.map((cat) {
                final isSel = _category == cat['key'];
                return GestureDetector(
                  onTap: () => setState(() => _category = cat['key']!),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSel
                          ? AppColors.primary
                          : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9)),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSel
                            ? AppColors.primary
                            : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                      ),
                    ),
                    child: Text(
                      cat['label']!,
                      style: TextStyle(
                        color: isSel ? Colors.white : (isDark ? Colors.white : Colors.black),
                        fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // Quantity & Unit
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Miqdori',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      CupertinoTextField(
                        controller: _quantityController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: textStyle,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Birligi',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () {
                          // iOS Action Sheet for Unit selection
                          showCupertinoModalPopup(
                            context: context,
                            builder: (ctx) => CupertinoActionSheet(
                              title: const Text('Birlikni tanlang'),
                              actions: _units.map((u) {
                                return CupertinoActionSheetAction(
                                  onPressed: () {
                                    setState(() => _unit = u);
                                    Navigator.of(ctx).pop();
                                  },
                                  child: Text(u),
                                );
                              }).toList(),
                              cancelButton: CupertinoActionSheetAction(
                                isDefaultAction: true,
                                onPressed: () => Navigator.of(ctx).pop(),
                                child: const Text('Bekor qilish'),
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _unit,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                              ),
                              const Icon(CupertinoIcons.chevron_down, size: 16, color: Colors.grey),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Expiration Date
            const Text(
              'Saqlash muddati (Tugash sanasi)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: _showIosDatePicker,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat('dd.MM.yyyy').format(_expirationDate),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const Icon(CupertinoIcons.calendar, size: 20, color: AppColors.primary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: CupertinoButton(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(14),
                onPressed: _save,
                child: Text(
                  widget.initialItem == null ? 'Qo\'shish' : 'Saqlash',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
