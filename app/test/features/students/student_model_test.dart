import 'package:flutter_test/flutter_test.dart';
import 'package:profexcellent/features/shared/students/data/models/student_model.dart';

void main() {
  group('StudentModel.fromJson', () {
    test('parses full API payload', () {
      final m = StudentModel.fromJson({
        'id': 42,
        'school_id': 7,
        'class_id': 3,
        'first_name': 'Jean',
        'last_name': 'Dupont',
        'gender': 'male',
        'date_of_birth': '2012-03-15',
        'photo_url': 'https://x/p.png',
        'address': 'Rue 1',
        'enrollment_date': '2024-09-01',
        'status': 'active',
        'medical_notes': 'none',
        'class_name': 'CM2 A',
        'created_at': '2025-01-01T10:00:00Z',
        'updated_at': '2025-02-01T10:00:00Z',
      });
      expect(m.id, '42');
      expect(m.schoolId, '7');
      expect(m.classId, '3');
      expect(m.firstName, 'Jean');
      expect(m.lastName, 'Dupont');
      expect(m.gender, 'male');
      expect(m.status, 'active');
      expect(m.photoUrl, 'https://x/p.png');
      expect(m.className, 'CM2 A');
      expect(m.dateOfBirth?.month, 3);
      expect(m.enrollmentDate?.year, 2024);
    });

    test('fills defaults when fields are missing', () {
      final m = StudentModel.fromJson({});
      expect(m.id, '');
      expect(m.schoolId, '');
      expect(m.classId, isNull);
      expect(m.firstName, '');
      expect(m.lastName, '');
      expect(m.gender, 'male');
      expect(m.status, 'active');
      expect(m.dateOfBirth, isNull);
      expect(m.photoUrl, isNull);
      expect(m.className, isNull);
    });
  });

  group('StudentModel.fullName', () {
    test('joins first and last then trims ends', () {
      expect(
        const StudentModel(
          id: '1',
          schoolId: '1',
          firstName: 'Ada',
          lastName: 'Lovelace',
          gender: 'female',
          status: 'active',
        ).fullName,
        'Ada Lovelace',
      );
    });

    test('handles empty parts', () {
      expect(
        const StudentModel(
          id: '1',
          schoolId: '1',
          firstName: '',
          lastName: 'Solo',
          gender: 'male',
          status: 'active',
        ).fullName,
        'Solo',
      );
    });
  });
}
