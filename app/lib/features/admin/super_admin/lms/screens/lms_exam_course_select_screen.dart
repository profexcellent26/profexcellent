import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/super_admin/lms/screens/lms_course_action_select_screen.dart';

class LmsExamCourseSelectScreen extends StatelessWidget {
  const LmsExamCourseSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LmsCourseActionSelectScreen(
      appBarTitleKey: 'lms.exams.select_course_title',
      breadcrumbTailKey: 'lms.exams.breadcrumb_select_course',
      searchHintKey: 'lms.exams.search_course_hint',
      emptyHintKey: 'lms.exams.select_course_empty',
      actionLabelKey: 'lms.exams.view_exams',
      pathForCourse: (id) => '/admin/lms/courses/$id/exams',
    );
  }
}
