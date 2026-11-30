import '../../../core/database/demo_database.dart';
import '../domain/school_class.dart';
import '../domain/student.dart';
import 'school_repository.dart';

class SqliteSchoolRepository implements SchoolRepository {
  SqliteSchoolRepository(this.database);
  final DemoDatabase database;
  @override
  List<SchoolClass> classes() => database.db.select('SELECT * FROM school_classes ORDER BY grade, section').map((r) => SchoolClass(
    id: r['id'] as String, year: r['school_year'] as String, grade: r['grade'] as int, section: r['section'] as String,
  )).toList(growable: false);
  @override
  List<Student> students(String classId) => database.db.select('SELECT * FROM students WHERE class_id = ? ORDER BY id', [classId]).map((r) => Student(
    id: r['id'] as String, classId: r['class_id'] as String, alias: r['alias'] as String,
  )).toList(growable: false);
}
