import 'dart:math';
import '../../../core/database/demo_database.dart';
import '../domain/school_class.dart';
import '../domain/student.dart';
import 'school_repository.dart';

class SqliteSchoolRepository implements SchoolRepository {
  SqliteSchoolRepository(this.database);
  final DemoDatabase database;
  static final _random = Random.secure();
  String _id() => List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2,'0')).join();
  @override
  List<SchoolClass> classes() => database.db.select('SELECT * FROM school_classes ORDER BY school_year DESC, grade, section').map((r) => SchoolClass(
    id: r['id'] as String, year: r['school_year'] as String, grade: r['grade'] as int, section: r['section'] as String,
    schoolId: r['school_id'] as String, groupId: r['group_id'] as String?, archived: r['archived'] == 1,
  )).toList(growable: false);
  @override
  List<Student> students(String classId) => database.db.select('SELECT * FROM students WHERE class_id = ? ORDER BY alias,id', [classId]).map((r) => Student(
    id: r['id'] as String, classId: r['class_id'] as String, alias: r['alias'] as String,
  )).toList(growable: false);
  List<String> years() => database.db.select('SELECT label FROM school_years ORDER BY label DESC').map((r) => r['label'] as String).toList();
  void addYear(String year) {
    final parts=year.split('/');
    if(parts.length!=2 || parts.any((p)=>p.length!=4 || int.tryParse(p)==null) || int.parse(parts[1])!=int.parse(parts[0])+1) {
      throw ArgumentError('Anno scolastico non valido');
    }
    database.db.execute('INSERT OR IGNORE INTO school_years VALUES (?)',[year]);
  }
  String addClass(String year,int grade,String section) {
    final id=_id();
    final c=SchoolClass(id:id,year:year,grade:grade,section:section);
    if(!years().contains(year)) throw StateError('Anno non presente');
    database.db.execute('INSERT INTO school_classes(id,school_year,grade,section,school_id,group_id) VALUES (?,?,?,?,?,?)',
      [id,year,grade,c.section,'demo-school',id]);
    return id;
  }
  void _active(String id) {
    if(database.db.select('SELECT id FROM school_classes WHERE id=? AND archived=0',[id]).isEmpty) throw StateError('Classe non attiva');
  }
  T _transaction<T>(T Function() action) {
    database.db.execute('BEGIN IMMEDIATE');
    try { final result=action(); database.db.execute('COMMIT'); return result; }
    catch (_) {database.db.execute('ROLLBACK'); rethrow;}
  }
  String addDemoStudent(String classId) => _transaction(() {
    _active(classId);
    final id=_id();
    final alias='Alunno dimostrativo ${id.substring(0,6)}';
    database.db.execute('INSERT INTO identities VALUES (?,?)',[id,alias]);
    database.db.execute('INSERT INTO students(id,class_id,alias,identity_id) VALUES (?,?,?,?)',[id,classId,alias,id]);
    return id;
  });
  /// Only teacher-confirmed enrollment IDs advance. Others remain in the historical record.
  String? closeClass(String sourceId, Set<String> advancing) => _transaction(() {
    _active(sourceId);
    final source=classes().singleWhere((c)=>c.id==sourceId);
    final roster=database.db.select('SELECT * FROM students WHERE class_id=?',[sourceId]);
    if(!roster.map((r)=>r['id']).toSet().containsAll(advancing)) throw ArgumentError('Iscrizione non valida');
    if(source.grade==5 && advancing.isNotEmpty) throw ArgumentError('Percorso concluso');
    String? target;
    if(source.grade<5 && advancing.isNotEmpty) {
      final y=int.parse(source.year.split('/').first)+1;
      final next='$y/${y+1}';
      addYear(next);
      target=_id();
      database.db.execute('INSERT INTO school_classes(id,school_year,grade,section,school_id,group_id) VALUES (?,?,?,?,?,?)',
        [target,next,source.grade+1,source.section,source.schoolId,source.groupId??source.id]);
      for(final r in roster.where((r)=>advancing.contains(r['id']))) {
        database.db.execute('INSERT INTO students(id,class_id,alias,identity_id) VALUES (?,?,?,?)',
          [_id(),target,r['alias'],r['identity_id']]);
      }
    }
    database.db.execute('UPDATE school_classes SET archived=1 WHERE id=?',[sourceId]);
    database.db.execute('INSERT INTO transitions VALUES (?,?,?)',[sourceId,target,DateTime.now().toUtc().toIso8601String()]);
    return target;
  });
}
