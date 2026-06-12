import 'package:flutter/material.dart';

import '../models/grade_model.dart';

/// Grade row — UI completes in Phase 2 Message 6.
class GradeCard extends StatelessWidget {
  const GradeCard({super.key, required this.grade});

  final GradeModel grade;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(grade.label ?? ''),
      subtitle: Text(grade.subjectName ?? ''),
      trailing: Text(grade.scoreOutOf20?.toString() ?? ''),
    );
  }
}
