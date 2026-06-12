import 'package:profexcellent/features/auth/data/models/auth_user_model.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/subscription_model.dart';

/// Feature key constants — single source of truth.
abstract final class FeatureKeys {
  static const attendance = 'attendance';
  static const timetable = 'timetable';
  static const exams = 'exams';
  static const reportCards = 'report_cards';
  static const fees = 'fees';
  static const hrPayroll = 'hr_payroll';
  static const library = 'library';
  static const inventory = 'inventory';
  static const chat = 'chat';
  static const aiAnalytics = 'ai_analytics';
  static const admissions = 'admissions';
  static const lmsCourses = 'lms_courses';
}

/// Determines whether a user can access a gated feature.
/// This is the single source of truth for feature-gating logic.
abstract final class FeatureGuard {
  static bool canAccess(
    String featureKey, {
    required SubscriptionModel? subscription,
    required AuthUserModel? user,
  }) {
    // Super admin bypasses all gates.
    if (user?.role == 'super_admin') return true;

    if (subscription == null) return false;

    // Trial → all features unlocked.
    if (subscription.isTrial) return true;

    // Expired or suspended → all locked.
    if (subscription.isExpired || subscription.isSuspended) return false;

    return subscription.plan.hasFeature(featureKey);
  }
}
