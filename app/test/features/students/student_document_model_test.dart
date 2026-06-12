import 'package:flutter_test/flutter_test.dart';
import 'package:profexcellent/features/shared/students/data/models/student_document_model.dart';

void main() {
  group('StudentDocumentModel.fromJson', () {
    test('parses full payload', () {
      final d = StudentDocumentModel.fromJson({
        'id': 5,
        'student_id': 9,
        'school_id': 1,
        'document_type': 'birth_cert',
        'file_name': 'doc.pdf',
        'file_url': 'https://cdn/x/doc.pdf',
        'uploaded_at': '2025-01-02 15:00:00',
      });
      expect(d.id, '5');
      expect(d.studentId, '9');
      expect(d.schoolId, '1');
      expect(d.documentType, 'birth_cert');
      expect(d.fileName, 'doc.pdf');
      expect(d.fileUrl, 'https://cdn/x/doc.pdf');
      expect(d.uploadedAt, isNotNull);
    });

    test('defaults document_type to other when missing', () {
      final d = StudentDocumentModel.fromJson({
        'id': 1,
        'student_id': 1,
        'school_id': 1,
        'file_name': 'x',
        'file_url': 'y',
      });
      expect(d.documentType, 'other');
      expect(d.fileName, 'x');
      expect(d.fileUrl, 'y');
    });

    test('missing ids stringify to empty', () {
      final d = StudentDocumentModel.fromJson({});
      expect(d.id, '');
      expect(d.fileUrl, '');
    });
  });
}
