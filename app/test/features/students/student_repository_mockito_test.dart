import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:profexcellent/features/shared/students/data/models/student_model.dart';
import 'package:profexcellent/features/shared/students/data/repositories/student_repository.dart';

@GenerateMocks([StudentRepository])
import 'student_repository_mockito_test.mocks.dart';

void main() {
  test('fetchStudents can be stubbed and verified with mockito', () async {
    final mock = MockStudentRepository();
    when(
      mock.fetchStudents(
        search: anyNamed('search'),
        classId: anyNamed('classId'),
        status: anyNamed('status'),
        page: anyNamed('page'),
        perPage: anyNamed('perPage'),
      ),
    ).thenAnswer(
      (_) async => (
        items: <StudentModel>[
          const StudentModel(
            id: '1',
            schoolId: '1',
            firstName: 'X',
            lastName: 'Y',
            gender: 'male',
            status: 'active',
          ),
        ],
        lastPage: 1,
        currentPage: 1,
        fromCache: false,
      ),
    );

    final r = await mock.fetchStudents();
    expect(r.items.length, 1);
    expect(r.fromCache, isFalse);

    verify(
      mock.fetchStudents(
        search: anyNamed('search'),
        classId: anyNamed('classId'),
        status: anyNamed('status'),
        page: anyNamed('page'),
        perPage: anyNamed('perPage'),
      ),
    ).called(1);
  });
}
