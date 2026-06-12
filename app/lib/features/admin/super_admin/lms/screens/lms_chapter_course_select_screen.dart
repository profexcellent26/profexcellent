import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/super_admin/lms/screens/lms_course_action_select_screen.dart';

class LmsChapterCourseSelectScreen extends StatelessWidget {
  const LmsChapterCourseSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LmsCourseActionSelectScreen(
      appBarTitleKey: 'lms.courses.select_for_chapters',
      breadcrumbTailKey: 'lms.courses.breadcrumb_select',
      searchHintKey: 'lms.courses.search_hint',
      emptyHintKey: 'lms.chapters.select_course_hint',
      actionLabelKey: 'lms.courses.view_chapters',
      pathForCourse: (id) => '/admin/lms/courses/$id/chapters',
    );
  }
}
