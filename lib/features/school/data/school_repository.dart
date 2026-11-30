import '../domain/school_class.dart';
import '../domain/student.dart';

abstract interface class SchoolRepository {
  List<SchoolClass> classes();
  List<Student> students(String classId);
}

class DemoSchoolRepository implements SchoolRepository {
  @override
  List<SchoolClass> classes() => List.generate(5, (i) => SchoolClass(
    id: 'class-${i + 1}', year: '2026/2027', grade: i + 1, section: 'A',
  ));

  @override
  List<Student> students(String classId) => List.generate(3, (i) => Student(
    id: '$classId-${i + 1}', classId: classId, alias: 'Alunno dimostrativo ${i + 1}',
  ));
}
