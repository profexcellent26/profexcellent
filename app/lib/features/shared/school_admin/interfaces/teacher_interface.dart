/// Teacher web interface for a school-scoped user (`role: prof`).
///
/// Shell and routes live under **`/prof/*`**. The shell provides sidebar + top bar
/// (desktop/web-oriented layout). Integrate via [GoRouter] — do not mount the shell
/// without a router child.
library school_admin_teacher;

import 'package:flutter/widgets.dart';
import 'package:profexcellent/features/teacher/prof_v2/prof_shell_screen.dart'
    show ProfTeacherShellScreen;

export 'package:profexcellent/features/teacher/prof_v2/prof_shell_screen.dart'
    show ProfTeacherShellScreen, ProfV2ShellScreen;

export 'package:profexcellent/features/shared/school_admin/shared/responsive/breakpoints.dart';
export 'package:profexcellent/features/shared/school_admin/shared/responsive/responsive_builder.dart';
export 'package:profexcellent/features/shared/school_admin/teacher/presentation/layouts/teacher_mobile_layout.dart';
export 'package:profexcellent/features/shared/school_admin/teacher/presentation/layouts/teacher_web_layout.dart';
export 'package:profexcellent/features/shared/school_admin/teacher/presentation/widgets/teacher_hybrid_scaffold.dart';

/// Route prefixes and primary entry points for the teacher UI.
abstract final class TeacherSchoolRoutes {
  static const String prefix = '/prof';
  static const String dashboard = '/prof/dashboard';
  static const String students = '/prof/etudiants';
  static const String groups = '/prof/groupes';
  static const String subjects = '/prof/matieres';
  static const String sessions = '/prof/seances';
  static const String live = '/prof/live';
  static const String exams = '/prof/exams';
  static const String attendance = '/prof/presences';
  static const String reports = '/prof/rapports';
  static const String timetable = '/prof/emploi-du-temps';
  static const String finance = '/prof/finance';
  static const String settings = '/prof/parametres';
}

/// Typedef for documentation: teacher shell expects a routed child (page body).
typedef TeacherShellBuilder = Widget Function(BuildContext context, Widget child);

/// Canonical shell widget for the teacher interface.
typedef TeacherShellScreen = ProfTeacherShellScreen;
