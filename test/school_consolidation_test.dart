import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:maestro_ai/core/database/demo_database.dart';
import 'package:maestro_ai/features/school/data/sqlite_school_repository.dart';
import 'package:maestro_ai/features/assessments/data/sqlite_evaluation_repository.dart';
import 'package:maestro_ai/features/assessments/domain/evaluation.dart';
import 'package:maestro_ai/features/assessments/domain/rubric.dart';
void main(){
 test('institution uniqueness, transfer and custom period',(){
  final db=DemoDatabase(sqlite3.openInMemory());addTearDown(db.close);
  final school=SqliteSchoolRepository(db);
  final other=school.addSchool('Altro istituto');
  final cls=school.addClass('2026/2027',1,'A',schoolId:other);
  final original=school.students('class-1').first.id;
  final period=school.addPeriod('demo-school','2026/2027','Intermedio');
  final repo=SqliteEvaluationRepository(db);
  repo.save(PeriodicEvaluation(studentId:original,subject:'Italiano',period:EvaluationPeriod.first,periodId:period,judgment:SyntheticJudgment.buono,rubricId:'demo',rubricVersion:1,descriptor:'Demo'));
  final next=school.transferStudent(original,cls);
  expect(school.hasExited(original),isTrue);
  expect(school.students(cls).single.id,next);
  expect(repo.all().single.periodId,period);
  expect(repo.all().single.studentId,original);
  expect(db.db.select('PRAGMA foreign_key_check'),isEmpty);
 });
}
