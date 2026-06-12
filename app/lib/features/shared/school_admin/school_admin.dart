/// School-level role interfaces: **Teacher**, **Student**, and **Parent** entry points,
/// shells, and route constants. Use this library to import all three without reaching
/// into feature folders individually.
library school_admin;

export 'interfaces/parent_interface.dart';
export 'interfaces/student_interface.dart';
export 'interfaces/teacher_interface.dart';
export 'screens/school_info_screen.dart';

export 'shared/responsive/breakpoints.dart';
export 'shared/responsive/responsive_builder.dart';
export 'teacher/presentation/layouts/teacher_mobile_layout.dart';
export 'teacher/presentation/layouts/teacher_web_layout.dart';
export 'teacher/presentation/widgets/teacher_hybrid_scaffold.dart';
export 'student/presentation/layouts/student_mobile_layout.dart';
export 'parent/presentation/layouts/parent_mobile_layout.dart';
