import 'package:flutter_test/flutter_test.dart';
import 'package:profexcellent/features/shared/students/data/models/class_model.dart';

void main() {
  group('ClassModel.fromJson', () {
    test('parses full payload', () {
      final c = ClassModel.fromJson({
        'id': 9,
        'school_id': 2,
        'name': 'Terminale',
        'section': 'S',
        'grade_level': 'T',
        'academic_year': '2025-2026',
        'teacher_id': 5,
        'capacity': 32,
        'created_at': '2025-01-01 12:00:00',
      });
      expect(c.id, '9');
      expect(c.schoolId, '2');
      expect(c.name, 'Terminale');
      expect(c.section, 'S');
      expect(c.gradeLevel, 'T');
      expect(c.academicYear, '2025-2026');
      expect(c.teacherId, '5');
      expect(c.capacity, 32);
      expect(c.createdAt, isNotNull);
    });

    test('missing optional fields become null or empty strings', () {
      final c = ClassModel.fromJson({'id': 1});
      expect(c.id, '1');
      expect(c.schoolId, '');
      expect(c.name, '');
      expect(c.section, isNull);
      expect(c.gradeLevel, isNull);
      expect(c.academicYear, isNull);
      expect(c.teacherId, isNull);
      expect(c.capacity, isNull);
    });
  });

  group('ClassModel.displayName', () {
    test('includes section when present', () {
      expect(
        const ClassModel(
          id: '1',
          schoolId: '1',
          name: 'Form 2',
          section: 'B',
        ).displayName,
        'Form 2 — B',
      );
    });

    test('name only when section empty', () {
      expect(
        const ClassModel(
          id: '1',
          schoolId: '1',
          name: 'Solo',
          section: '',
        ).displayName,
        'Solo',
      );
    });
  });
}
