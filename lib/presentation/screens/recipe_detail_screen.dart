import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/recipe_model.dart';
import '../widgets/ios_card.dart';

class RecipeDetailScreen extends StatefulWidget {
  final RecipeModel recipe;

  const RecipeDetailScreen({super.key, required this.recipe});

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  final List<bool> _completedSteps = [];
  Timer? _timer;
  int _secondsLeft = 0;
  bool _isTimerRunning = false;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _completedSteps.addAll(List.generate(widget.recipe.stepByStepInstructions.length, (_) => false));
    _secondsLeft = widget.recipe.prepTimeMinutes * 60;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _toggleTimer() {
    if (_isTimerRunning) {
      _timer?.cancel();
      setState(() => _isTimerRunning = false);
    } else {
      setState(() => _isTimerRunning = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_secondsLeft > 0) {
          setState(() => _secondsLeft--);
        } else {
          timer.cancel();
          setState(() => _isTimerRunning = false);
          _showCookingFinishedDialog();
        }
      });
    }
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _isTimerRunning = false;
      _secondsLeft = widget.recipe.prepTimeMinutes * 60;
    });
  }

  void _showCookingFinishedDialog() async {
    try {
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.play(AssetSource('audio/alarm.m4a'));
    } catch (e) {
      debugPrint("Audio error: $e");
    }

    if (!mounted) return;

    showCupertinoDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Column(
          children: [
            Icon(CupertinoIcons.check_mark_circled_solid, color: AppColors.primary, size: 40),
            SizedBox(height: 8),
            Text('🎉 Muvaffaqiyatli tugatdingiz!'),
          ],
        ),
        content: Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Text(
            '"${widget.recipe.title}" tayyor bo\'ldi.\n\nYoqimli ishtaha! 🍽️✨',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () async {
              await _audioPlayer.stop();
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Rahmat, yoqimli bo\'ldi'),
          ),
        ],
      ),
    ).then((_) async {
      await _audioPlayer.stop();
    });
  }

  String _formatTimerTime(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: CupertinoNavigationBar(
        middle: Text(
          widget.recipe.title,
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: (isDark ? AppColors.bgDark : AppColors.bgLight).withValues(alpha: 0.8),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Header Card
              IosCard(
                margin: EdgeInsets.zero,
                backgroundColor: AppColors.primaryLight,
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                child: Row(
                  children: [
                    Text(
                      widget.recipe.recipeEmoji,
                      style: const TextStyle(fontSize: 48),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.recipe.title,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '⏱️ ${widget.recipe.prepTimeMinutes} daqiqa  •  🔥 ${widget.recipe.caloriesApprox} kkal  •  📊 ${widget.recipe.difficulty}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Interactive Cooking Timer Bar
              IosCard(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(CupertinoIcons.timer, color: AppColors.primary, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Pishirish Taymeri',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        Text(
                          _formatTimerTime(_secondsLeft),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: CupertinoButton(
                            padding: EdgeInsets.zero,
                            color: _isTimerRunning ? AppColors.useSoonAmber : AppColors.primary,
                            borderRadius: BorderRadius.circular(12),
                            onPressed: _toggleTimer,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _isTimerRunning
                                      ? CupertinoIcons.pause_fill
                                      : CupertinoIcons.play_fill,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _isTimerRunning ? 'Pauza' : 'Boshlash',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        CupertinoButton(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(12),
                          onPressed: _resetTimer,
                          child: Icon(
                            CupertinoIcons.restart,
                            color: isDark ? Colors.white : Colors.black,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Ingredients checklist
              const Text(
                'Masalliqlar ro\'yxati',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              IosCard(
                margin: EdgeInsets.zero,
                child: Column(
                  children: widget.recipe.matchingIngredients.map((ing) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Icon(
                            CupertinoIcons.checkmark_alt_circle_fill,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            ing,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 20),

              // Step-by-Step Instructions
              const Text(
                'Bosqichma-bosqich tayyorlash',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),

              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: widget.recipe.stepByStepInstructions.length,
                itemBuilder: (context, index) {
                  final isDone = _completedSteps[index];
                  final stepText = widget.recipe.stepByStepInstructions[index];

                  return IosCard(
                    margin: const EdgeInsets.only(bottom: 8),
                    onTap: () {
                      setState(() {
                        _completedSteps[index] = !_completedSteps[index];
                      });
                    },
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          isDone
                              ? CupertinoIcons.checkmark_square_fill
                              : CupertinoIcons.square,
                          color: isDone ? AppColors.primary : Colors.grey,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            stepText,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isDone ? FontWeight.normal : FontWeight.w600,
                              decoration: isDone ? TextDecoration.lineThrough : null,
                              color: isDone
                                  ? (isDark ? Colors.white38 : Colors.black38)
                                  : (isDark ? Colors.white : Colors.black),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
