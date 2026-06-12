import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

enum ProfSkeletonVariant { card, listItem, profile, chart, table }

/// Shimmer placeholders for loading states.
class ProfSkeletonLoader extends StatelessWidget {
  const ProfSkeletonLoader({
    super.key,
    this.variant = ProfSkeletonVariant.card,
    this.itemCount = 5,
  });

  final ProfSkeletonVariant variant;
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerHighest;
    final highlight = Theme.of(context).colorScheme.surface;

    Widget box(double w, double h, {double r = AppRadius.small}) {
      return Shimmer.fromColors(
        baseColor: base,
        highlightColor: highlight,
        child: Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: base,
            borderRadius: BorderRadius.circular(r),
          ),
        ),
      );
    }

    switch (variant) {
      case ProfSkeletonVariant.card:
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: box(double.infinity, 120, r: AppRadius.medium),
        );
      case ProfSkeletonVariant.listItem:
        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: itemCount,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (_, __) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: [
                box(48, 48, r: 24),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    box(double.infinity, 14),
                    const SizedBox(height: AppSpacing.xs),
                    box(120, 12),
                  ],
                )),
              ],
            ),
          ),
        );
      case ProfSkeletonVariant.profile:
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              box(96, 96, r: 48),
              const SizedBox(height: AppSpacing.md),
              box(200, 20),
              const SizedBox(height: AppSpacing.xs),
              box(140, 14),
            ],
          ),
        );
      case ProfSkeletonVariant.chart:
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: box(double.infinity, 200, r: AppRadius.medium),
        );
      case ProfSkeletonVariant.table:
        return Column(
          children: List.generate(
            itemCount,
            (i) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: box(double.infinity, 40),
            ),
          ),
        );
    }
  }
}
