import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

/// Student shell "Courses" tab — LMS course catalog lives in the main app;
/// this screen explains navigation and links back to the dashboard.
class StudentCoursesScreen extends StatelessWidget {
  const StudentCoursesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('nav.courses'.tr()),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.menu_book_outlined,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'student_courses.title'.tr(),
                textAlign: TextAlign.center,
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 18,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'student_courses.subtitle'.tr(),
                textAlign: TextAlign.center,
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                  size: 14,
                  weight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                onPressed: () => context.go('/student/dashboard'),
                child: Text('nav.dashboard'.tr()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
