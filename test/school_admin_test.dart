import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:maestro_ai/core/database/demo_database.dart';
import 'package:maestro_ai/features/school/data/sqlite_school_repository.dart';
import 'package:maestro_ai/features/assessments/data/sqlite_evaluation_repository.dart';
import 'package:maestro_ai/features/assessments/domain/evaluation.dart';
void main(){
  test('school setup, period labels and closed enrollment preserve history',(){
    final db=DemoDatabase(sqlite3.openInMemory());addTearDown(db.close);
    final repo=SqliteSchoolRepository(db);
    final school=repo.addSchool('Istituto fittizio');
    repo.addYear('2030/2031');
    final cls=repo.addClass('2030/2031',2,'B',schoolId:school);
    expect(repo.classes().singleWhere((c)=>c.id==cls).schoolId,school);
    repo.setPeriodLabels(school,'2030/2031','Quadrimestre 1','Quadrimestre 2');
    expect(repo.periodLabels(school,'2030/2031'),('Quadrimestre 1','Quadrimestre 2'));
    final student=repo.addStudent(cls,'Nome fittizio');
    repo.renameStudent(student,'Nome corretto');
    final eval=SqliteEvaluationRepository(db);
    eval.addEvidence(LearningEvidence(studentId:student,subject:'Italiano',observation:'Demo',recordedAt:DateTime.now()));
    repo.exitStudent(student);
    expect(repo.activeStudents(cls),isEmpty);
    expect(repo.students(cls).single.alias,'Nome corretto');
    expect(eval.evidence().single.observation,'Demo');
    expect(()=>eval.addEvidence(LearningEvidence(studentId:student,subject:'Italiano',observation:'Demo',recordedAt:DateTime.now())),throwsStateError);
    expect(()=>repo.closeClass(cls,{student}),throwsArgumentError);
    repo.closeClass(cls,{});
    expect(repo.classes().singleWhere((c)=>c.id==cls).archived,isTrue);
  });
}
