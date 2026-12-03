import '../../../core/database/demo_database.dart';
import '../domain/evaluation.dart';
import '../domain/rubric.dart';
import 'evaluation_repository.dart';

class SqliteEvaluationRepository implements EvaluationRepository {
  SqliteEvaluationRepository(this.database);
  final DemoDatabase database;

  @override
  List<PeriodicEvaluation> all() => database.db.select('SELECT * FROM evaluations ORDER BY student_id, subject, period').map((r) => PeriodicEvaluation(
    studentId: r['student_id'] as String, subject: r['subject'] as String,
    period: r['period']=='finalPeriod'?EvaluationPeriod.finalPeriod:EvaluationPeriod.first,
    periodId:r['period'] as String,
    judgment: SyntheticJudgment.values.byName(r['judgment'] as String),
    rubricId: r['rubric_id'] as String, rubricVersion: r['rubric_version'] as int,
    descriptor: r['descriptor'] as String,
  )).toList(growable: false);

  void _assertActive(String id) {
    if(database.db.select('SELECT s.id FROM students s JOIN school_classes c ON c.id=s.class_id WHERE s.id=? AND c.archived=0 AND s.id NOT IN (SELECT student_id FROM enrollment_exits)',[id]).isEmpty) throw StateError('Iscrizione non attiva');
  }

  @override
  void save(PeriodicEvaluation e) {
    _assertActive(e.studentId);
    if(e.periodId!='first'&&e.periodId!='finalPeriod'&&database.db.select('SELECT p.id FROM extra_periods p JOIN school_classes c ON c.school_id=p.school_id AND c.school_year=p.school_year JOIN students s ON s.class_id=c.id WHERE s.id=? AND p.id=?',[e.studentId,e.periodId]).isEmpty)throw ArgumentError('Periodo non valido');
    database.db.execute("""
      INSERT INTO evaluations VALUES (?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(student_id, subject, period) DO UPDATE SET
      judgment=excluded.judgment, rubric_id=excluded.rubric_id,
      rubric_version=excluded.rubric_version, descriptor=excluded.descriptor
    """, [e.studentId, e.subject, e.periodId, e.judgment.name, e.rubricId, e.rubricVersion, e.descriptor]);
  }

  @override
  List<LearningEvidence> evidence() => database.db.select('SELECT * FROM evidence ORDER BY id DESC').map((r) => LearningEvidence(
    studentId: r['student_id'] as String, subject: r['subject'] as String,
    observation: r['observation'] as String, recordedAt: DateTime.parse(r['recorded_at'] as String),
  )).toList(growable: false);

  @override
  void addEvidence(LearningEvidence item) {
    _assertActive(item.studentId);
    database.db.execute('INSERT INTO evidence(student_id, subject, observation, recorded_at) VALUES (?, ?, ?, ?)',
      [item.studentId, item.subject, item.observation, item.recordedAt.toUtc().toIso8601String()]);
  }
}
