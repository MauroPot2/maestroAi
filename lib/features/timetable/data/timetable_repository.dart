import 'dart:math';
import '../../../core/database/demo_database.dart';
import '../../lessons/data/lesson_repository.dart';

class TeacherSubject {
  const TeacherSubject(this.id,this.name,this.color,this.objectives);
  final String id,name,objectives;
  final int color;
}
class TeachingAssignment {
  const TeachingAssignment(this.id,this.classId,this.subjectId);
  final String id,classId,subjectId;
}
class TimetableSlot {
  const TimetableSlot({this.id='',required this.assignmentId,required this.weekday,required this.start,required this.end,required this.from,required this.until});
  final String id,assignmentId,from,until;
  final int weekday,start,end;
}
class TimetableException {
  const TimetableException(this.id,this.day,this.reason,this.slotId);
  final String id,day,reason;
  final String? slotId;
}
class TimetableRepository {
  TimetableRepository(this.database);
  final DemoDatabase database;
  final _random=Random.secure();
  String _id()=>List.generate(16,(_)=>_random.nextInt(256).toRadixString(16).padLeft(2,'0')).join();
  bool _date(String value){final d=DateTime.tryParse(value);return d!=null&&lessonDay(d)==value;}
  List<TeacherSubject> subjects()=>database.db.select('SELECT * FROM teacher_subjects ORDER BY name').map((r)=>TeacherSubject(r['id'] as String,r['name'] as String,r['color'] as int,r['objectives'] as String)).toList();
  String saveSubject(String name,int color,String objectives,{String? id}){
    name=name.trim();
    if(name.isEmpty||name.length>100||color<0||color>5||objectives.length>4000)throw ArgumentError('Disciplina non valida');
    final key=id??_id();
    database.db.execute('INSERT INTO teacher_subjects VALUES (?,?,?,?) ON CONFLICT(id) DO UPDATE SET name=excluded.name,color=excluded.color,objectives=excluded.objectives',[key,name,color,objectives.trim()]);
    return key;
  }
  void removeSubject(String id)=>database.db.execute('DELETE FROM teacher_subjects WHERE id=?',[id]);
  List<TeachingAssignment> assignments()=>database.db.select('SELECT * FROM teaching_assignments ORDER BY class_id,subject_id').map((r)=>TeachingAssignment(r['id'] as String,r['class_id'] as String,r['subject_id'] as String)).toList();
  String assign(String classId,String subjectId){
    if(database.db.select('SELECT id FROM school_classes WHERE id=? AND archived=0',[classId]).isEmpty)throw StateError('Classe non attiva');
    final id=_id();
    database.db.execute('INSERT INTO teaching_assignments VALUES (?,?,?)',[id,classId,subjectId]);return id;
  }
  void removeAssignment(String id)=>database.db.execute('DELETE FROM teaching_assignments WHERE id=?',[id]);
  List<TimetableSlot> slots()=>database.db.select('SELECT * FROM timetable_slots ORDER BY weekday,start_min,valid_from').map((r)=>TimetableSlot(id:r['id'] as String,assignmentId:r['assignment_id'] as String,weekday:r['weekday'] as int,start:r['start_min'] as int,end:r['end_min'] as int,from:r['valid_from'] as String,until:r['valid_until'] as String)).toList();
  String saveSlot(TimetableSlot s){
    if(!_date(s.from)||!_date(s.until)||s.from.compareTo(s.until)>0||s.weekday<1||s.weekday>7||s.start<0||s.end>1440||s.start>=s.end)throw ArgumentError('Fascia non valida');
    final db=database.db;
    final id=s.id.isEmpty?_id():s.id;
    db.execute('BEGIN IMMEDIATE');
    try{
      if(db.select('SELECT a.id FROM teaching_assignments a JOIN school_classes c ON c.id=a.class_id WHERE a.id=? AND c.archived=0',[s.assignmentId]).isEmpty)throw StateError('Assegnazione non attiva');
      if(s.id.isNotEmpty&&db.select('SELECT id FROM timetable_slots WHERE id=?',[id]).isEmpty)throw StateError('Fascia assente');
      if(db.select('SELECT id FROM timetable_slots WHERE id<>? AND weekday=? AND start_min<? AND end_min>? AND valid_from<=? AND valid_until>=?',[id,s.weekday,s.end,s.start,s.until,s.from]).isNotEmpty)throw StateError('Orari sovrapposti');
      // Keep materialized occurrences immutable. Changes apply only to future, unmaterialized dates.
      if(s.id.isNotEmpty&&db.select('SELECT slot_id FROM timetable_occurrences WHERE slot_id=?',[id]).isNotEmpty)throw StateError('Fascia già utilizzata: termina la validità e crea una nuova fascia');
      db.execute('INSERT INTO timetable_slots VALUES (?,?,?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET assignment_id=excluded.assignment_id,weekday=excluded.weekday,start_min=excluded.start_min,end_min=excluded.end_min,valid_from=excluded.valid_from,valid_until=excluded.valid_until',[id,s.assignmentId,s.weekday,s.start,s.end,s.from,s.until]);
      db.execute('COMMIT');return id;
    }catch(_){db.execute('ROLLBACK');rethrow;}
  }
  void endSlot(String id,String until){
    final s=slots().singleWhere((s)=>s.id==id);
    if(!_date(until)||until.compareTo(s.from)<0||until.compareTo(s.until)>0)throw ArgumentError('Data non valida');
    database.db.execute('UPDATE timetable_slots SET valid_until=? WHERE id=?',[until,id]);
  }
  void removeSlot(String id)=>database.db.execute('DELETE FROM timetable_slots WHERE id=?',[id]);
  List<TimetableException> exceptions()=>database.db.select('SELECT * FROM timetable_exceptions ORDER BY day').map((r)=>TimetableException(r['id'] as String,r['day'] as String,r['reason'] as String,r['slot_id'] as String?)).toList();
  String suspend(String day,String reason,{String? slotId}){
    if(!_date(day)||reason.trim().isEmpty||reason.length>200)throw ArgumentError('Sospensione non valida');
    final id=_id();database.db.execute('INSERT INTO timetable_exceptions VALUES (?,?,?,?)',[id,day,reason.trim(),slotId]);return id;
  }
  void removeException(String id)=>database.db.execute('DELETE FROM timetable_exceptions WHERE id=?',[id]);
  /// Virtual slots: no writes on calendar browsing. Existing lessons take precedence.
  List<Lesson> suggestions(DateTime monday,{String? classId}){
    final db=database.db;
    final result=<Lesson>[];
    for(var i=0;i<7;i++){
      final d=DateTime(monday.year,monday.month,monday.day+i),day=lessonDay(d);
      final rows=db.select("""
        SELECT s.*,a.class_id,m.name,m.objectives FROM timetable_slots s
        JOIN teaching_assignments a ON a.id=s.assignment_id
        JOIN teacher_subjects m ON m.id=a.subject_id JOIN school_classes c ON c.id=a.class_id
        WHERE c.archived=0 AND s.weekday=? AND s.valid_from<=? AND s.valid_until>=?
        AND (? IS NULL OR a.class_id=?)
        AND NOT EXISTS(SELECT 1 FROM timetable_exceptions e WHERE e.day=? AND (e.slot_id IS NULL OR e.slot_id=s.id))
        AND NOT EXISTS(SELECT 1 FROM timetable_occurrences o WHERE o.slot_id=s.id AND o.day=?)
        AND NOT EXISTS(SELECT 1 FROM lessons l WHERE l.day=? AND l.status<>'cancelled' AND l.start_min<s.end_min AND l.end_min>s.start_min)
        ORDER BY s.start_min
      """,[d.weekday,day,day,classId,classId,day,day,day]);
      for(final r in rows){result.add(Lesson(id:'slot:${r['id']}:$day',classId:r['class_id'] as String,day:day,start:r['start_min'] as int,end:r['end_min'] as int,subject:r['name'] as String,title:r['name'] as String,objectives:r['objectives'] as String));}
    }
    return result;
  }
  /// Save a suggested lesson and its occurrence atomically through the lesson repository.
  String materialize(Lesson suggestion,Lesson edited){
    final parts=suggestion.id.split(':');
    if(parts.length!=3||parts.first!='slot')throw ArgumentError('Fascia non valida');
    return LessonRepository(database).save(edited,occurrence:(parts[1],parts[2]));
  }
  void skip(Lesson suggestion){
    final parts=suggestion.id.split(':');
    if(parts.length!=3||parts.first!='slot')throw ArgumentError('Fascia non valida');
    suspend(parts[2],'Lezione annullata',slotId:parts[1]);
  }
}
