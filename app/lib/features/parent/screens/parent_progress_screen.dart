import 'package:flutter/material.dart';
import 'package:profexcellent/features/parent/controllers/parent_controller.dart';
import 'package:profexcellent/features/parent/screens/parent_child_attendance_screen.dart';
import 'package:profexcellent/features/parent/screens/parent_child_grades_screen.dart';
import 'package:profexcellent/features/parent/screens/parent_child_lessons_screen.dart';
import 'package:profexcellent/features/parent/widgets/child_switcher.dart';
import 'package:profexcellent/locator.dart';

const Color _kPurple = Color(0xFF534AB7);

/// Tabs: grades · attendance · lessons for the selected child.
class ParentProgressScreen extends StatelessWidget {
  const ParentProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pc = locator<ParentController>();
    return AnimatedBuilder(
      animation: pc,
      builder: (context, _) {
        final children = pc.dashboard?.children ?? [];
        final subtitle =
            pc.selectedChild?.name ?? '';
        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black87,
              elevation: 0,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Progress',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: Colors.black54,
                      ),
                    ),
                ],
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: ChildSwitcher(
                    children: children,
                    selectedId: pc.selectedChildId,
                    onChanged: (id) => pc.selectChild(id),
                  ),
                ),
              ],
              bottom: const TabBar(
                labelColor: _kPurple,
                unselectedLabelColor: Colors.black54,
                indicatorColor: _kPurple,
                tabs: [
                  Tab(text: 'Grades'),
                  Tab(text: 'Attendance'),
                  Tab(text: 'Lessons'),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                ParentChildGradesScreen(childId: pc.selectedChildId),
                ParentChildAttendanceScreen(childId: pc.selectedChildId),
                ParentChildLessonsScreen(childId: pc.selectedChildId),
              ],
            ),
          ),
        );
      },
    );
  }
}
