/// Parent interface for guardians (`role: parent`).
///
/// Primary dashboard and navigation use **`/parent/*`** with [ProfWorkspaceScaffold]
/// in the app router (mobile-style nav). Screens are standard Flutter pages registered
/// on those routes.
library school_admin_parent;

export 'package:profexcellent/features/shared/dashboard/parent_home_page.dart'
    show ParentHomePage;

export 'package:profexcellent/features/shared/school_admin/shared/responsive/breakpoints.dart';
export 'package:profexcellent/features/shared/school_admin/shared/responsive/responsive_builder.dart';
export 'package:profexcellent/features/shared/school_admin/parent/presentation/layouts/parent_mobile_layout.dart';

/// Route prefixes and primary entry points for the parent UI.
abstract final class ParentSchoolRoutes {
  static const String prefix = '/parent';
  static const String dashboard = '/parent/dashboard';
  static const String timetable = '/parent/timetable';
  static const String grades = '/parent/grades';
  static const String fees = '/parent/fees';
  static const String chat = '/parent/chat';
  static const String attendance = '/parent/attendance';
  static const String childProgress = '/parent/child-progress';
}
