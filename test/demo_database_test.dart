import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:maestro_ai/core/database/demo_database.dart';
import 'package:maestro_ai/features/assessments/data/sqlite_evaluation_repository.dart';
import 'package:maestro_ai/features/assessments/domain/evaluation.dart';
import 'package:maestro_ai/features/assessments/domain/rubric.dart';
import 'package:maestro_ai/features/school/data/sqlite_school_repository.dart';

void main() {
  test('schema seeds classes and retains evaluations across reopening', () {
    final temp = Directory.systemTemp.createTempSync('maestro_test_');
    addTearDown(() => temp.deleteSync(recursive: true));
    final path = '${temp.path}${Platform.pathSeparator}demo.sqlite';
    var db = DemoDatabase(sqlite3.open(path));
    final school = SqliteSchoolRepository(db);
    expect(school.classes(), hasLength(5));
    expect(school.students('class-1'), hasLength(3));
    final repo = SqliteEvaluationRepository(db);
    PeriodicEvaluation entry(SyntheticJudgment judgment) => PeriodicEvaluation(
      studentId: 'class-1-1', subject: 'Italiano', period: EvaluationPeriod.first,
      judgment: judgment, rubricId: 'demo', rubricVersion: 1, descriptor: 'Snapshot',
    );
    repo.save(entry(SyntheticJudgment.buono));
    repo.save(entry(SyntheticJudgment.ottimo));
    repo.addEvidence(LearningEvidence(studentId: 'class-1-1', subject: 'Italiano', observation: 'Demo', recordedAt: DateTime.utc(2026)));
    db.close();
    db = DemoDatabase(sqlite3.open(path));
    try {
      final reopened = SqliteEvaluationRepository(db);
      expect(reopened.all(), hasLength(1));
      expect(reopened.all().single.judgment, SyntheticJudgment.ottimo);
      expect(reopened.all().single.descriptor, 'Snapshot');
      expect(reopened.evidence().single.observation, 'Demo');
      expect(SqliteSchoolRepository(db).classes(), hasLength(5));
    } finally { db.close(); }
  });
  test('foreign keys reject unknown students', () {
    final db = DemoDatabase(sqlite3.openInMemory());
    addTearDown(db.close);
    expect(() => SqliteEvaluationRepository(db).addEvidence(LearningEvidence(
      studentId: 'unknown', subject: 'Italiano', observation: 'Demo', recordedAt: DateTime.utc(2026),
    )), throwsA(isA<SqliteException>()));
  });
}
