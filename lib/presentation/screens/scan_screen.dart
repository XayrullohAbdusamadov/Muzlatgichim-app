import 'package:flutter/foundation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/gemini_service.dart';
import '../../data/models/ingredient_model.dart';
import '../providers/pantry_provider.dart';
import '../providers/recipe_provider.dart';
import '../widgets/ios_card.dart';
import '../widgets/expiration_badge.dart';
import '../widgets/add_ingredient_dialog.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with SingleTickerProviderStateMixin {
  Uint8List? _selectedImageBytes;
  bool _isScanning = false;
  GeminiAnalysisResult? _scanResult;
  final List<IngredientModel> _selectedForImport = [];
  late AnimationController _animController;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _openCameraAndScan() async {
    try {
      final status = await Permission.camera.status;
      if (status.isGranted) {
        await _launchCameraPicker();
      } else if (status.isPermanentlyDenied) {
        if (mounted) {
          _showCameraPermissionDeniedDialog(permanentlyDenied: true);
        }
      } else {
        final reqStatus = await Permission.camera.request();
        if (reqStatus.isGranted) {
          await _launchCameraPicker();
        } else if (reqStatus.isPermanentlyDenied) {
          if (mounted) {
            _showCameraPermissionDeniedDialog(permanentlyDenied: true);
          }
        } else {
          if (mounted) {
            _showCameraPermissionDeniedDialog(permanentlyDenied: false);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        _showCameraPermissionDeniedDialog(permanentlyDenied: false);
      }
    }
  }

  Future<void> _launchCameraPicker() async {
    final XFile? photo = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );

    if (photo != null) {
      final bytes = await photo.readAsBytes();
      setState(() {
        _selectedImageBytes = bytes;
        _scanResult = null;
        _selectedForImport.clear();
      });
      _runAiScan(bytes);
    }
  }

  void _showCameraPermissionDeniedDialog({bool permanentlyDenied = false}) {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(CupertinoIcons.camera_fill, color: AppColors.urgentRose, size: 22),
            SizedBox(width: 8),
            Text('Kameraga ruxsat yo\'q'),
          ],
        ),
        content: Padding(
          padding: const EdgeInsets.only(top: 10.0),
          child: Text(
            permanentlyDenied
                ? 'Muzlatgich mahsulotlarini skanerlash uchun ilova sozlamalaridan kameraga ruxsat berishingiz kerak.\n\nSozlamalarni ochish uchun "Sozlamalarni ochish" tugmasini bosing.'
                : 'Muzlatgich mahsulotlarini skanerlash uchun kameraga ruxsat berilishi kerak.\n\nQayta urinish uchun "Ruxsat berish" tugmasini bosing.',
            textAlign: TextAlign.center,
          ),
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('Bekor qilish'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () async {
              Navigator.of(ctx).pop();
              if (permanentlyDenied) {
                await openAppSettings();
              } else {
                _openCameraAndScan();
              }
            },
            child: Text(
              permanentlyDenied ? 'Sozlamalarni ochish' : 'Ruxsat berish & Qayta urinish',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (file != null) {
        final bytes = await file.readAsBytes();
        setState(() {
          _selectedImageBytes = bytes;
          _scanResult = null;
          _selectedForImport.clear();
        });
        _runAiScan(bytes);
      }
    } catch (e) {
      debugPrint("Gallery error: $e");
    }
  }

  Future<void> _runAiScan(Uint8List bytes) async {
    setState(() => _isScanning = true);
    final recipeProvider = Provider.of<RecipeProvider>(context, listen: false);

    final result = await GeminiService.analyzeFridgeImage(
      imageBytes: bytes,
      customApiKey: recipeProvider.apiKey,
    );

    if (mounted) {
      setState(() {
        _isScanning = false;
        _scanResult = result;
        _selectedForImport.clear();
        _selectedForImport.addAll(result.detectedIngredients);
      });

      final pantryProvider = Provider.of<PantryProvider>(context, listen: false);
      pantryProvider.setWasteAlert(result.wasteAlert);
    }
  }

  void _resetCameraScan() {
    setState(() {
      _selectedImageBytes = null;
      _scanResult = null;
      _selectedForImport.clear();
    });
  }

  void _importSelectedIngredients() {
    if (_selectedForImport.isEmpty) return;
    final pantryProvider = Provider.of<PantryProvider>(context, listen: false);
    pantryProvider.addIngredientsBatch(_selectedForImport);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${_selectedForImport.length} ta mahsulot muzlatgichga saqlandi! 🎉',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              const Text(
                'AI Muzlatgich Skaneri',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Kamera & Skaner',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Muzlatgichingizni rasmga oling. Gemini Vision AI masalliqlarni avtomatik aniqlaydi va muzlatgichga qo\'shadi.',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                ),
              ),
              const SizedBox(height: 16),

              // VIEWFINDER & PREVIEW BOX
              Container(
                height: 280,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.black,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: _isScanning ? AppColors.primary : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                    width: 2.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    )
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // 1. CAPTURED IMAGE PREVIEW
                      if (_selectedImageBytes != null)
                        Image.memory(
                          _selectedImageBytes!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                        )
                      // 2. INITIAL PROMPT STATE
                      else
                        Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryLight,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  CupertinoIcons.camera_viewfinder,
                                  size: 48,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Kamera tayyor',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Rasmga olish uchun pastdagi tugmani bosing',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Laser Scan Beam Animation
                      if (_isScanning) ...[
                        AnimatedBuilder(
                          animation: _animController,
                          builder: (context, child) {
                            return Positioned(
                              top: _animController.value * 240,
                              left: 0,
                              right: 0,
                              child: Container(
                                height: 4,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      AppColors.primary.withValues(alpha: 0.1),
                                      AppColors.primary,
                                      AppColors.primary.withValues(alpha: 0.1),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(alpha: 0.9),
                                      blurRadius: 14,
                                      spreadRadius: 3,
                                    )
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        Container(
                          color: Colors.black.withValues(alpha: 0.4),
                          child: const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CupertinoActivityIndicator(color: Colors.white, radius: 16),
                                SizedBox(height: 12),
                                Text(
                                  'Gemini AI masalliqlarni tahlil qilmoqda...',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // CAMERA ACTION BUTTON (On-Demand Permission & Launch)
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: CupertinoButton(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(16),
                      onPressed: _isScanning ? null : _openCameraAndScan,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(CupertinoIcons.camera_fill, color: Colors.white, size: 22),
                          SizedBox(width: 8),
                          Text(
                            'Suratga olish & Skanerlash',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_selectedImageBytes != null) ...[
                    const SizedBox(width: 10),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(16),
                      onPressed: _resetCameraScan,
                      child: Icon(
                        CupertinoIcons.refresh,
                        color: isDark ? Colors.white : Colors.black,
                        size: 20,
                      ),
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 10),

              // Gallery Upload Sub-option
              Center(
                child: TextButton.icon(
                  onPressed: _pickImageFromGallery,
                  icon: const Icon(CupertinoIcons.photo, size: 16, color: AppColors.primary),
                  label: const Text(
                    'Galereyadan fayl yuklash',
                    style: TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w600),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // AI SCAN RESULTS SECTION
              if (_scanResult != null) ...[
                // AI Recommendation Banner
                IosCard(
                  margin: EdgeInsets.zero,
                  backgroundColor: const Color(0xFFECFDF5),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                  child: Row(
                    children: [
                      const Text('💡', style: TextStyle(fontSize: 24)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _scanResult!.wasteAlert,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF065F46),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Aniqlangan masalliqlar (${_scanResult!.detectedIngredients.length})',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          if (_selectedForImport.length == _scanResult!.detectedIngredients.length) {
                            _selectedForImport.clear();
                          } else {
                            _selectedForImport.clear();
                            _selectedForImport.addAll(_scanResult!.detectedIngredients);
                          }
                        });
                      },
                      child: Text(
                        _selectedForImport.length == _scanResult!.detectedIngredients.length
                            ? 'Barchasini bekor qilish'
                            : 'Barchasini tanlash',
                        style: const TextStyle(fontSize: 13, color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Scanned Items List with Selectable Checkboxes
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _scanResult!.detectedIngredients.length,
                  itemBuilder: (context, index) {
                    final item = _scanResult!.detectedIngredients[index];
                    final isChecked = _selectedForImport.contains(item);

                    return IosCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      onTap: () {
                        setState(() {
                          if (isChecked) {
                            _selectedForImport.remove(item);
                          } else {
                            _selectedForImport.add(item);
                          }
                        });
                      },
                      child: Row(
                        children: [
                          Icon(
                            isChecked
                                ? CupertinoIcons.checkmark_circle_fill
                                : CupertinoIcons.circle,
                            color: isChecked ? AppColors.primary : Colors.grey,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            item.categoryEmoji,
                            style: const TextStyle(fontSize: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '${item.quantity} ${item.unit} • ${item.categoryDisplayNameUzbek}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? AppColors.textSecondaryDark
                                        : AppColors.textSecondaryLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ExpirationBadge(ingredient: item),
                          const SizedBox(width: 8),
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size.square(32),
                            onPressed: () async {
                              final updated = await AddIngredientModal.show(
                                context,
                                initialItem: item,
                              );
                              if (updated != null) {
                                setState(() {
                                  // Update item in detectedIngredients
                                  final idx = _scanResult!.detectedIngredients.indexWhere((e) => e.id == item.id);
                                  if (idx != -1) {
                                    _scanResult!.detectedIngredients[idx] = updated;
                                  }
                                  // Update item in selectedForImport if present
                                  final importIdx = _selectedForImport.indexWhere((e) => e.id == item.id);
                                  if (importIdx != -1) {
                                    _selectedForImport[importIdx] = updated;
                                  }
                                });
                              }
                            },
                            child: const Icon(
                              CupertinoIcons.pencil,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 16),

                // Save to Pantry Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: CupertinoButton(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(16),
                    onPressed: _importSelectedIngredients,
                    child: Text(
                      'Muzlatgichga saqlash (${_selectedForImport.length})',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
