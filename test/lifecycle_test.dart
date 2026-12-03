import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:maestro_ai/core/database/demo_database.dart';
import 'package:maestro_ai/features/school/data/sqlite_school_repository.dart';

void main(){
  test('transition preserves identity and creates a distinct enrollment',(){
    final db=DemoDatabase(sqlite3.openInMemory());
    addTearDown(db.close);
    final repo=SqliteSchoolRepository(db);
    final old=repo.students('class-1').first.id;
    final target=repo.closeClass('class-1',{old})!;
    expect(repo.classes().singleWhere((c)=>c.id=='class-1').archived,isTrue);
    expect(repo.students(target),hasLength(1));
    final next=repo.students(target).single.id;
    expect(next,isNot(old));
    expect(db.db.select('SELECT identity_id FROM students WHERE id=?',[next]).single['identity_id'],old);
    expect(()=>repo.closeClass('class-1',{}),throwsStateError);
  });
  test('fifth grade closes without creating a sixth',(){
    final db=DemoDatabase(sqlite3.openInMemory());
    addTearDown(db.close);
    final repo=SqliteSchoolRepository(db);
    expect(repo.closeClass('class-5',{}),isNull);
    expect(repo.classes().singleWhere((c)=>c.id=='class-5').archived,isTrue);
  });
}
