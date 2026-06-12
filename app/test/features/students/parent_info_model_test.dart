import 'package:flutter_test/flutter_test.dart';
import 'package:profexcellent/features/shared/students/data/models/parent_info_model.dart';

void main() {
  group('ParentInfoModel.fromJson', () {
    test('parses full payload', () {
      final p = ParentInfoModel.fromJson({
        'id': 100,
        'student_id': 12,
        'school_id': 3,
        'father_name': 'F',
        'mother_name': 'M',
        'phone_primary': '+111',
        'phone_secondary': '+222',
        'email': 'e@e.com',
        'address': 'Addr',
        'occupation': 'Doc',
        'created_at': '2025-06-01T00:00:00Z',
      });
      expect(p.id, '100');
      expect(p.studentId, '12');
      expect(p.schoolId, '3');
      expect(p.fatherName, 'F');
      expect(p.motherName, 'M');
      expect(p.phonePrimary, '+111');
      expect(p.phoneSecondary, '+222');
      expect(p.email, 'e@e.com');
      expect(p.address, 'Addr');
      expect(p.occupation, 'Doc');
      expect(p.createdAt, isNotNull);
    });

    test('missing fields use safe defaults', () {
      final p = ParentInfoModel.fromJson({});
      expect(p.id, '');
      expect(p.studentId, '');
      expect(p.schoolId, '');
      expect(p.fatherName, isNull);
      expect(p.email, isNull);
    });
  });
}
