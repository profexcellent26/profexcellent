import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profexcellent/features/shared/students/data/models/class_model.dart';
import 'package:profexcellent/features/shared/students/data/models/parent_info_model.dart';
import 'package:profexcellent/features/shared/students/data/models/student_document_model.dart';
import 'package:profexcellent/features/shared/students/data/models/student_model.dart';
import 'package:profexcellent/features/shared/students/data/repositories/student_repository.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';

class _MockStudentRepository extends Mock implements StudentRepository {}

void main() {
  late _MockStudentRepository repo;
  late StudentProvider provider;

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
  });

  final studentA = const StudentModel(
    id: '1',
    schoolId: '10',
    firstName: 'A',
    lastName: 'One',
    gender: 'male',
    status: 'active',
  );

  final studentB = const StudentModel(
    id: '2',
    schoolId: '10',
    firstName: 'B',
    lastName: 'Two',
    gender: 'female',
    status: 'active',
  );

  setUp(() {
    repo = _MockStudentRepository();
    provider = StudentProvider(repo);
  });

  group('loadStudents', () {
    test('sets loading then loaded with items', () async {
      when(
        () => repo.fetchStudents(
          search: any(named: 'search'),
          classId: any(named: 'classId'),
          status: any(named: 'status'),
          page: any(named: 'page'),
          perPage: any(named: 'perPage'),
        ),
      ).thenAnswer(
        (_) async => (
          items: [studentA],
          lastPage: 1,
          currentPage: 1,
          fromCache: false,
        ),
      );

      await provider.loadStudents();
      expect(provider.state, StudentUiState.loaded);
      expect(provider.students, [studentA]);
      expect(provider.errorKey, isNull);
      expect(provider.fromOfflineCache, isFalse);
      verify(
        () => repo.fetchStudents(
          search: null,
          classId: null,
          status: null,
          page: 1,
          perPage: 20,
        ),
      ).called(1);
    });

    test('empty list yields empty state', () async {
      when(
        () => repo.fetchStudents(
          search: any(named: 'search'),
          classId: any(named: 'classId'),
          status: any(named: 'status'),
          page: any(named: 'page'),
          perPage: any(named: 'perPage'),
        ),
      ).thenAnswer(
        (_) async => (
          items: <StudentModel>[],
          lastPage: 1,
          currentPage: 1,
          fromCache: false,
        ),
      );

      await provider.loadStudents();
      expect(provider.state, StudentUiState.empty);
      expect(provider.students, isEmpty);
    });

    test('StudentRepositoryException sets error and clears list', () async {
      when(
        () => repo.fetchStudents(
          search: any(named: 'search'),
          classId: any(named: 'classId'),
          status: any(named: 'status'),
          page: any(named: 'page'),
          perPage: any(named: 'perPage'),
        ),
      ).thenThrow(StudentRepositoryException('app.error.network'));

      await provider.loadStudents();
      expect(provider.state, StudentUiState.error);
      expect(provider.errorKey, 'app.error.network');
      expect(provider.students, isEmpty);
    });

    test('fromCache flag propagates to fromOfflineCache', () async {
      when(
        () => repo.fetchStudents(
          search: any(named: 'search'),
          classId: any(named: 'classId'),
          status: any(named: 'status'),
          page: any(named: 'page'),
          perPage: any(named: 'perPage'),
        ),
      ).thenAnswer(
        (_) async => (
          items: [studentA],
          lastPage: 1,
          currentPage: 1,
          fromCache: true,
        ),
      );

      await provider.loadStudents();
      expect(provider.fromOfflineCache, isTrue);
    });
  });

  group('loadMore', () {
    test('appends page when hasMore and first page returned lastPage > 1',
        () async {
      var fetchCalls = 0;
      when(
        () => repo.fetchStudents(
          search: any(named: 'search'),
          classId: any(named: 'classId'),
          status: any(named: 'status'),
          page: any(named: 'page'),
          perPage: any(named: 'perPage'),
        ),
      ).thenAnswer((_) async {
        fetchCalls++;
        if (fetchCalls == 1) {
          return (
            items: List.generate(20, (i) => studentA),
            lastPage: 2,
            currentPage: 1,
            fromCache: false,
          );
        }
        return (
          items: [studentB],
          lastPage: 2,
          currentPage: 2,
          fromCache: false,
        );
      });

      await provider.loadStudents();
      expect(provider.students.length, 20);
      expect(provider.hasMore, isTrue);

      await provider.loadMore();
      expect(provider.students.length, 21);
      expect(provider.state, StudentUiState.loaded);
    });

    test('append failure keeps loaded state when list non-empty', () async {
      var calls = 0;
      when(
        () => repo.fetchStudents(
          search: any(named: 'search'),
          classId: any(named: 'classId'),
          status: any(named: 'status'),
          page: any(named: 'page'),
          perPage: any(named: 'perPage'),
        ),
      ).thenAnswer((_) async {
        calls++;
        if (calls == 1) {
          return (
            items: List.generate(20, (i) => studentA),
            lastPage: 2,
            currentPage: 1,
            fromCache: false,
          );
        }
        throw StudentRepositoryException('app.error.network');
      });

      await provider.loadStudents();
      await provider.loadMore();
      expect(provider.state, StudentUiState.loaded);
      expect(provider.students.length, 20);
      expect(provider.errorKey, 'app.error.network');
    });
  });

  group('loadStudentById', () {
    test('success stores detail and documents', () async {
      final parent = ParentInfoModel.fromJson({
        'id': 1,
        'student_id': 1,
        'school_id': 1,
      });
      final doc = StudentDocumentModel.fromJson({
        'id': 1,
        'student_id': 1,
        'school_id': 1,
        'document_type': 'other',
        'file_name': 'f',
        'file_url': 'u',
      });

      when(() => repo.fetchStudentById('99')).thenAnswer(
        (_) async => (
          student: studentA,
          parent: parent,
          documents: [doc],
          fromCache: false,
        ),
      );

      await provider.loadStudentById('99');
      expect(provider.state, StudentUiState.loaded);
      expect(provider.detail, studentA);
      expect(provider.detailParent, parent);
      expect(provider.detailDocuments, [doc]);
    });

    test('failure sets error and clears detail', () async {
      when(() => repo.fetchStudentById('x')).thenThrow(
        StudentRepositoryException('app.error.permission_denied'),
      );

      await provider.loadStudentById('x');
      expect(provider.state, StudentUiState.error);
      expect(provider.detail, isNull);
      expect(provider.errorKey, 'app.error.permission_denied');
    });
  });

  group('createStudent', () {
    test('returns id and sets loaded on success', () async {
      when(() => repo.createStudent(any())).thenAnswer((_) async => 'new-id');

      final id = await provider.createStudent({'student': {}});
      expect(id, 'new-id');
      expect(provider.state, StudentUiState.loaded);
    });

    test('returns null and sets error on failure', () async {
      when(() => repo.createStudent(any())).thenThrow(
        StudentRepositoryException('app.error.generic'),
      );

      final id = await provider.createStudent({});
      expect(id, isNull);
      expect(provider.state, StudentUiState.error);
    });
  });

  group('updateStudent', () {
    test('loaded on success', () async {
      when(() => repo.updateStudent('1', any())).thenAnswer((_) async {});

      await provider.updateStudent('1', {});
      expect(provider.state, StudentUiState.loaded);
    });

    test('error on failure', () async {
      when(() => repo.updateStudent('1', any())).thenThrow(
        StudentRepositoryException('app.error.server_support'),
      );

      await provider.updateStudent('1', {});
      expect(provider.state, StudentUiState.error);
      expect(provider.errorKey, 'app.error.server_support');
    });
  });

  group('deleteStudent', () {
    test('removes student and sets empty when last removed', () async {
      when(
        () => repo.fetchStudents(
          search: any(named: 'search'),
          classId: any(named: 'classId'),
          status: any(named: 'status'),
          page: any(named: 'page'),
          perPage: any(named: 'perPage'),
        ),
      ).thenAnswer(
        (_) async => (
          items: [studentA],
          lastPage: 1,
          currentPage: 1,
          fromCache: false,
        ),
      );
      when(() => repo.deleteStudent('1')).thenAnswer((_) async {});

      await provider.loadStudents();
      await provider.deleteStudent('1');
      expect(provider.students, isEmpty);
      expect(provider.state, StudentUiState.empty);
    });
  });

  group('importStudents', () {
    test('returns tuple on success', () async {
      when(() => repo.importStudents('/p.csv')).thenAnswer(
        (_) async => (ok: 3, fail: 0, errors: <String>[]),
      );

      final r = await provider.importStudents('/p.csv');
      expect(r.ok, 3);
      expect(provider.state, StudentUiState.loaded);
    });

    test('rethrows and sets error on failure', () async {
      when(() => repo.importStudents('/x')).thenThrow(
        StudentRepositoryException('app.error.network'),
      );

      expect(() => provider.importStudents('/x'), throwsA(isA<StudentRepositoryException>()));
      expect(provider.state, StudentUiState.error);
    });
  });

  group('loadClasses', () {
    test('populates classes and clears loading', () async {
      final cls = ClassModel.fromJson({
        'id': 1,
        'school_id': 1,
        'name': 'C1',
      });
      when(() => repo.fetchClasses(academicYear: any(named: 'academicYear')))
          .thenAnswer(
        (_) async => (classes: [cls], fromCache: false),
      );

      await provider.loadClasses();
      expect(provider.classesLoading, isFalse);
      expect(provider.classes, [cls]);
      expect(provider.classesErrorKey, isNull);
    });

    test('sets classesErrorKey on failure', () async {
      when(() => repo.fetchClasses(academicYear: any(named: 'academicYear')))
          .thenThrow(StudentRepositoryException('app.error.generic'));

      await provider.loadClasses();
      expect(provider.classesLoading, isFalse);
      expect(provider.classesErrorKey, 'app.error.generic');
    });
  });

  group('uploadDocument', () {
    test('forwards to repository', () async {
      when(
        () => repo.uploadStudentDocument('1', '/f', 'other'),
      ).thenAnswer((_) async {});

      await provider.uploadDocument('1', '/f', 'other');
      verify(() => repo.uploadStudentDocument('1', '/f', 'other')).called(1);
    });
  });

  group('downloadIdCard', () {
    test('forwards to repository', () async {
      when(() => repo.downloadIdCardBytes('7')).thenAnswer((_) async => [1, 2]);

      final bytes = await provider.downloadIdCard('7');
      expect(bytes, [1, 2]);
    });
  });

  group('resetListState', () {
    test('clears students and idle state', () async {
      when(
        () => repo.fetchStudents(
          search: any(named: 'search'),
          classId: any(named: 'classId'),
          status: any(named: 'status'),
          page: any(named: 'page'),
          perPage: any(named: 'perPage'),
        ),
      ).thenAnswer(
        (_) async => (
          items: [studentA],
          lastPage: 1,
          currentPage: 1,
          fromCache: false,
        ),
      );
      await provider.loadStudents();
      provider.resetListState();
      expect(provider.state, StudentUiState.idle);
      expect(provider.students, isEmpty);
    });
  });
}
