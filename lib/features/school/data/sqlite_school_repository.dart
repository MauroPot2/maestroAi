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
  String addClass(String year,int grade,String section,{String schoolId='demo-school'}) {
    final id=_id();
    final c=SchoolClass(id:id,year:year,grade:grade,section:section);
    if(section.trim().length>12)throw ArgumentError('Sezione troppo lunga');
    if(!schools().containsKey(schoolId))throw StateError('Istituto non presente');
    if(!years().contains(year)) throw StateError('Anno non presente');
    database.db.execute('INSERT INTO school_classes(id,school_year,grade,section,school_id,group_id) VALUES (?,?,?,?,?,?)',
      [id,year,grade,c.section,schoolId,id]);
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
  Map<String,String> schools()=>{for(final r in database.db.select('SELECT * FROM schools ORDER BY label'))r['id'] as String:r['label'] as String};
  String addSchool(String label){
    final name=label.trim();
    if(name.isEmpty||name.length>120||schools().values.any((v)=>v.toLowerCase()==name.toLowerCase()))throw ArgumentError('Istituto non valido o duplicato');
    final id=_id();
    database.db.execute('INSERT INTO schools VALUES (?,?)',[id,name]);
    return id;
  }
  void renameSchool(String id,String label){
    final name=label.trim();
    if(!schools().containsKey(id)||name.isEmpty||name.length>120||schools().entries.any((e)=>e.key!=id&&e.value.toLowerCase()==name.toLowerCase()))throw ArgumentError('Istituto non valido');
    database.db.execute('UPDATE schools SET label=? WHERE id=?',[name,id]);
  }
  (String,String) periodLabels(String schoolId,String year){
    final rows=database.db.select('SELECT * FROM school_period_labels WHERE school_id=? AND school_year=?',[schoolId,year]);
    return rows.isEmpty?('Primo periodo','Finale'):(rows.single['first_label'] as String,rows.single['final_label'] as String);
  }
  void setPeriodLabels(String schoolId,String year,String first,String last){
    first=first.trim();last=last.trim();
    if(!schools().containsKey(schoolId)||!years().contains(year)||first.isEmpty||last.isEmpty||first.length>60||last.length>60||first.toLowerCase()==last.toLowerCase())throw ArgumentError('Periodi non validi');
    database.db.execute('INSERT INTO school_period_labels VALUES (?,?,?,?) ON CONFLICT(school_id,school_year) DO UPDATE SET first_label=excluded.first_label,final_label=excluded.final_label',[schoolId,year,first,last]);
  }
  Map<String,String> periods(String schoolId,String year){
    final labels=periodLabels(schoolId,year);
    return {'first':labels.$1,for(final r in database.db.select('SELECT id,label FROM extra_periods WHERE school_id=? AND school_year=? ORDER BY position,id',[schoolId,year]))r['id'] as String:r['label'] as String,'finalPeriod':labels.$2};
  }
  String addPeriod(String schoolId,String year,String label){
    final name=label.trim();
    if(!schools().containsKey(schoolId)||!years().contains(year)||name.isEmpty||name.length>60||periods(schoolId,year).values.any((v)=>v.toLowerCase()==name.toLowerCase()))throw ArgumentError('Periodo non valido');
    final id=_id();
    final position=database.db.select('SELECT COALESCE(MAX(position),0)+1 AS n FROM extra_periods WHERE school_id=? AND school_year=?',[schoolId,year]).single['n'];
    database.db.execute('INSERT INTO extra_periods VALUES (?,?,?,?,?)',[id,schoolId,year,name,position]);
    return id;
  }
  String transferStudent(String studentId,String targetClass)=>_transaction((){
    final row=database.db.select('SELECT * FROM students WHERE id=?',[studentId]).single;
    final source=classes().singleWhere((c)=>c.id==row['class_id']);
    final target=classes().singleWhere((c)=>c.id==targetClass);
    _active(source.id);_active(targetClass);
    if(hasExited(studentId)||source.id==targetClass||source.year!=target.year)throw StateError('Trasferimento non valido');
    final id=_id();
    database.db.execute('INSERT INTO students(id,class_id,alias,identity_id) VALUES (?,?,?,?)',[id,targetClass,row['alias'],row['identity_id']]);
    final now=DateTime.now().toUtc().toIso8601String();
    database.db.execute('INSERT INTO enrollment_exits VALUES (?,?)',[studentId,now]);
    database.db.execute('INSERT INTO enrollment_transfers VALUES (?,?,?)',[studentId,id,now]);
    return id;
  });
  bool hasExited(String studentId)=>database.db.select('SELECT student_id FROM enrollment_exits WHERE student_id=?',[studentId]).isNotEmpty;
  List<Student> activeStudents(String classId)=>students(classId).where((s)=>!hasExited(s.id)).toList();
  String _name(String value){
    final name=value.trim();
    if(name.isEmpty||name.length>120)throw ArgumentError('Nome non valido');
    return name;
  }
  String addStudent(String classId,String name)=>_transaction((){
    _active(classId);final alias=_name(name);final id=_id();
    database.db.execute('INSERT INTO identities VALUES (?,?)',[id,alias]);
    database.db.execute('INSERT INTO students(id,class_id,alias,identity_id) VALUES (?,?,?,?)',[id,classId,alias,id]);
    return id;
  });
  void renameStudent(String studentId,String name)=>_transaction((){
    final alias=_name(name);
    final row=database.db.select('SELECT * FROM students WHERE id=?',[studentId]).single;
    _active(row['class_id'] as String);
    if(hasExited(studentId))throw StateError('Iscrizione chiusa');
    database.db.execute('UPDATE identities SET alias=? WHERE id=?',[alias,row['identity_id']]);
    // Preserve names in archived/exited enrollments.
    database.db.execute('UPDATE students SET alias=? WHERE identity_id=? AND class_id IN (SELECT id FROM school_classes WHERE archived=0) AND id NOT IN (SELECT student_id FROM enrollment_exits)',[alias,row['identity_id']]);
  });
  void exitStudent(String studentId)=>_transaction((){
    final row=database.db.select('SELECT class_id FROM students WHERE id=?',[studentId]).single;
    _active(row['class_id'] as String);
    database.db.execute('INSERT INTO enrollment_exits VALUES (?,?)',[studentId,DateTime.now().toUtc().toIso8601String()]);
  });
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
    if(!roster.where((r)=>!hasExited(r['id'] as String)).map((r)=>r['id']).toSet().containsAll(advancing)) throw ArgumentError('Iscrizione non valida');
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
