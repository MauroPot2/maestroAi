import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:maestro_ai/core/database/demo_database.dart';
import 'package:maestro_ai/core/security/encrypted_backup.dart';
import 'package:maestro_ai/features/school/data/sqlite_school_repository.dart';
import 'package:maestro_ai/features/assessments/data/sqlite_rubric_repository.dart';

void main(){
  test('rubric edits create a new version',(){
    final db=DemoDatabase(sqlite3.openInMemory());addTearDown(db.close);
    final repo=SqliteRubricRepository(db);
    final previous=repo.referenceRubric();
    repo.saveVersion(previous.levels,'Demo version 2');
    expect(repo.referenceRubric().version,2);
    expect(previous.version,1);
  });
  test('encrypted backup restores snapshot and rejects wrong password',() async {
    final db=DemoDatabase(sqlite3.openInMemory());addTearDown(db.close);
    final school=SqliteSchoolRepository(db);
    final backup=await EncryptedBackup.export(db,'example-password-123');
    expect(backup, isNot(contains('Alunno dimostrativo')));
    school.addDemoStudent('class-1');
    await expectLater(EncryptedBackup.restore(db,backup,'incorrect-password'),throwsA(anything));
    expect(school.students('class-1'),hasLength(4));
    await EncryptedBackup.restore(db,backup,'example-password-123');
    expect(school.students('class-1'),hasLength(3));
  },timeout:const Timeout(Duration(minutes:3)));
}
