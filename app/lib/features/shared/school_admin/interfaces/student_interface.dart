/// Student interface for a school-scoped user (`role: etudiant` / student flows).
///
/// Shell and routes live under **`/etudiant/*`**. Navigation uses a bottom bar; pages
/// are supplied by [GoRouter] as the shell child.
library school_admin_student;

import 'package:profexcellent/features/student/widgets/student_etudiant_shell_screen.dart'
    show EtudiantV2ShellScreen;

export 'package:profexcellent/features/student/widgets/student_etudiant_shell_screen.dart'
    show EtudiantV2ShellScreen;

export 'package:profexcellent/features/shared/school_admin/shared/responsive/breakpoints.dart';
export 'package:profexcellent/features/shared/school_admin/shared/responsive/responsive_builder.dart';
export 'package:profexcellent/features/shared/school_admin/student/presentation/layouts/student_mobile_layout.dart';

/// Route prefixes and primary entry points for the student UI.
abstract final class StudentSchoolRoutes {
  static const String prefix = '/etudiant';
  static const String dashboard = '/etudiant/dashboard';
  static const String sessions = '/etudiant/seances';
  static const String formations = '/etudiant/formations';
  static const String live = '/etudiant/live';
  static const String payments = '/etudiant/paiements';
  static const String attendance = '/etudiant/presences';
  static const String reports = '/etudiant/rapports';
}

/// Canonical shell widget for the student interface.
typedef StudentShellScreen = EtudiantV2ShellScreen;
