import 'dart:math';
import '../../../core/database/demo_database.dart';
enum LessonStatus { planned, done, cancelled }
String lessonDay(DateTime d)=>'${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
String lessonTime(int value)=>'${(value~/60).toString().padLeft(2,'0')}:${(value%60).toString().padLeft(2,'0')}';
class Lesson {
  const Lesson({this.id='',required this.classId,required this.day,required this.start,required this.end,required this.subject,required this.title,this.objectives='',this.activities='',this.notes='',this.status=LessonStatus.planned,this.completedAt,this.documents=const []});
  final String id,classId,day,subject,title,objectives,activities,notes;
  final int start,end;
  final LessonStatus status;
  final String? completedAt;
  final List<String> documents;
}
class LessonRepository {
  LessonRepository(this.database);
  final DemoDatabase database;
  final _random=Random.secure();
  Lesson _row(Map<String,Object?> r)=>Lesson(
    id:r['id'] as String,classId:r['class_id'] as String,day:r['day'] as String,start:r['start_min'] as int,end:r['end_min'] as int,
    subject:r['subject'] as String,title:r['title'] as String,objectives:r['objectives'] as String,activities:r['activities'] as String,
    notes:r['notes'] as String,status:LessonStatus.values.byName(r['status'] as String),completedAt:r['completed_at'] as String?,
    documents:database.db.select('SELECT document_id FROM lesson_documents WHERE lesson_id=? ORDER BY document_id',[r['id']]).map((v)=>v['document_id'] as String).toList(),
  );
  List<Lesson> week(DateTime monday,{String? classId})=>database.db.select(
    'SELECT * FROM lessons WHERE day>=? AND day<? AND (? IS NULL OR class_id=?) ORDER BY day,start_min,id',
    [lessonDay(monday),lessonDay(DateTime(monday.year,monday.month,monday.day+7)),classId,classId]).map(_row).toList();
  List<Lesson> history({String? classId})=>database.db.select("SELECT * FROM lessons WHERE status='done' AND (? IS NULL OR class_id=?) ORDER BY day DESC,start_min DESC",[classId,classId]).map(_row).toList();
  String save(Lesson lesson,{(String,String)? occurrence}){
    final parsed=DateTime.tryParse(lesson.day);
    if(parsed==null||lessonDay(parsed)!=lesson.day||lesson.start<0||lesson.end>1440||lesson.start>=lesson.end||lesson.title.trim().isEmpty||lesson.title.length>160||lesson.subject.trim().isEmpty||lesson.subject.length>100||[lesson.objectives,lesson.activities,lesson.notes].any((v)=>v.length>4000))throw ArgumentError('Lezione non valida');
    final db=database.db;
    final id=lesson.id.isEmpty?List.generate(16,(_)=>_random.nextInt(256).toRadixString(16).padLeft(2,'0')).join():lesson.id;
    db.execute('BEGIN IMMEDIATE');
    try{
      final existing=db.select('SELECT * FROM lessons WHERE id=?',[id]);
      if(lesson.id.isNotEmpty&&existing.isEmpty)throw StateError('Lezione assente');
      if(db.select('SELECT id FROM school_classes WHERE id=? AND archived=0',[lesson.classId]).isEmpty)throw StateError('Classe non attiva');
      if(lesson.status!=LessonStatus.cancelled&&db.select("SELECT id FROM lessons WHERE day=? AND id<>? AND status<>'cancelled' AND start_min<? AND end_min>?",[lesson.day,id,lesson.end,lesson.start]).isNotEmpty)throw StateError('Orario sovrapposto');
      final completed=lesson.status==LessonStatus.done?(existing.isNotEmpty?existing.single['completed_at'] as String?:null)??DateTime.now().toUtc().toIso8601String():null;
      db.execute('INSERT INTO lessons VALUES (?,?,?,?,?,?,?,?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET class_id=excluded.class_id,day=excluded.day,start_min=excluded.start_min,end_min=excluded.end_min,subject=excluded.subject,title=excluded.title,objectives=excluded.objectives,activities=excluded.activities,status=excluded.status,notes=excluded.notes,completed_at=excluded.completed_at',
        [id,lesson.classId,lesson.day,lesson.start,lesson.end,lesson.subject.trim(),lesson.title.trim(),lesson.objectives.trim(),lesson.activities.trim(),lesson.status.name,lesson.notes.trim(),completed]);
      db.execute('DELETE FROM lesson_documents WHERE lesson_id=?',[id]);
      for(final doc in lesson.documents.toSet()){
        db.execute('INSERT INTO lesson_documents VALUES (?,?)',[id,doc]);
      }
      if(occurrence!=null)db.execute('INSERT INTO timetable_occurrences VALUES (?,?,?)',[occurrence.$1,occurrence.$2,id]);
      db.execute('COMMIT');return id;
    }catch(_){db.execute('ROLLBACK');rethrow;}
  }
  void remove(String id){
    if(database.db.select('SELECT l.id FROM lessons l JOIN school_classes c ON c.id=l.class_id WHERE l.id=? AND c.archived=0',[id]).isEmpty)throw StateError('Lezione storica o assente');
    database.db.execute('DELETE FROM lessons WHERE id=?',[id]);
  }
}
