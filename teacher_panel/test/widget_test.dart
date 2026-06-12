import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:profexcellent_teacher/core/theme/app_theme.dart';

void main() {
  testWidgets('Teacher theme applies without error', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTeacherTheme(),
        home: const Scaffold(body: Text('ok')),
      ),
    );
    expect(find.text('ok'), findsOneWidget);
  });
}
