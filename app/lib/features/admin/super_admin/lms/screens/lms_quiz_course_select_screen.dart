import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/super_admin/lms/screens/lms_course_action_select_screen.dart';

class LmsQuizCourseSelectScreen extends StatelessWidget {
  const LmsQuizCourseSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LmsCourseActionSelectScreen(
      appBarTitleKey: 'lms.quizzes.select_course_title',
      breadcrumbTailKey: 'lms.quizzes.breadcrumb_select_course',
      searchHintKey: 'lms.exams.search_course_hint',
      emptyHintKey: 'lms.quizzes.select_course_empty',
      actionLabelKey: 'lms.quizzes.view_quizzes',
      pathForCourse: (id) => '/admin/lms/courses/$id/quizzes',
    );
  }
}
