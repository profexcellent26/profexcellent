import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

class AiGenerationProgressWidget extends StatefulWidget {
  const AiGenerationProgressWidget({
    super.key,
    required this.progress,
    this.labelKey = 'analytics.generation.in_progress',
    this.subtitleKey = 'analytics.generation.subtitle',
  });

  final int progress;
  final String labelKey;
  final String subtitleKey;

  @override
  State<AiGenerationProgressWidget> createState() =>
      _AiGenerationProgressWidgetState();
}

class _AiGenerationProgressWidgetState extends State<AiGenerationProgressWidget>
    with TickerProviderStateMixin {
  late final AnimationController _waveController;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _waveController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.progress.clamp(0, 100);

    return AnimatedBuilder(
      animation: Listenable.merge([_waveController, _pulseController]),
      builder: (_, __) {
        final pulse = 0.85 + (_pulseController.value * 0.15);
        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF4F46E5).withValues(alpha: 0.18 * pulse),
                const Color(0xFF6366F1).withValues(alpha: 0.10 * pulse),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppRadius.medium),
            border: Border.all(
              color: const Color(0xFF4F46E5).withValues(alpha: 0.30),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _SparkAvatar(progress: p, wave: _waveController.value),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      widget.labelKey.tr(),
                      style: AppTextStyles.forLocale(
                        context,
                        color: Theme.of(context).colorScheme.onSurface,
                        size: 14,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '$p%',
                    style: AppTextStyles.forLocale(
                      context,
                      color: const Color(0xFF4338CA),
                      size: 14,
                      weight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 10,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(color: const Color(0xFFD1D5DB)),
                      FractionallySizedBox(
                        widthFactor: p / 100,
                        alignment: Alignment.centerLeft,
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFF4338CA),
                                Color(0xFF6366F1),
                                Color(0xFF818CF8),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: List.generate(16, (i) {
                  final active = i <= (p / 6.25).floor();
                  final wave = math.sin(
                    (_waveController.value * (2 * math.pi)) + (i * 0.3),
                  );
                  final h = 8 + ((wave + 1) * 4);
                  return Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      height: active ? h : 6,
                      decoration: BoxDecoration(
                        color: active
                            ? const Color(0xFF4F46E5)
                            : const Color(0xFFA5B4FC),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                widget.subtitleKey.tr(),
                style: AppTextStyles.forLocale(
                  context,
                  color: AppColors.outlineLight,
                  size: 12,
                  weight: FontWeight.w400,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SparkAvatar extends StatelessWidget {
  const _SparkAvatar({
    required this.progress,
    required this.wave,
  });

  final int progress;
  final double wave;

  @override
  Widget build(BuildContext context) {
    final glow = 0.55 + (0.45 * math.sin(wave * math.pi * 2).abs());
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF4F46E5).withValues(alpha: glow),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Text('✨', style: TextStyle(fontSize: 16)),
          Positioned(
            bottom: -2,
            right: -2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                '$progress',
                style: const TextStyle(
                  color: Color(0xFF4338CA),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
