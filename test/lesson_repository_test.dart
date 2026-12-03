import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:maestro_ai/core/database/demo_database.dart';
import 'package:maestro_ai/features/lessons/data/lesson_repository.dart';
import 'package:maestro_ai/features/documents/data/document_repository.dart';
import 'package:maestro_ai/features/documents/domain/didactic_document.dart';
void main(){
 test('week, overlap, completion and linked documents',(){
  final db=DemoDatabase(sqlite3.openInMemory());addTearDown(db.close);
  final docs=DocumentRepository(db);
  final doc=docs.save(DidacticDocument(title:'Demo',subject:'Italiano',grade:1,instructions:'',blocks:const [DidacticBlock(kind:BlockKind.paragraph,text:'Demo')]));
  final repo=LessonRepository(db);
  final id=repo.save(Lesson(classId:'class-1',day:'2026-12-07',start:480,end:540,subject:'Italiano',title:'Lettura',documents:[doc]));
  expect(repo.week(DateTime(2026,12,7)).single.documents,[doc]);
  expect(()=>repo.save(const Lesson(classId:'class-2',day:'2026-12-07',start:500,end:560,subject:'Italiano',title:'Overlap')),throwsStateError);
  repo.save(Lesson(id:id,classId:'class-1',day:'2026-12-07',start:480,end:540,subject:'Italiano',title:'Lettura',status:LessonStatus.done,notes:'Svolta',documents:[doc]));
  expect(repo.history().single.completedAt,isNotNull);
  docs.remove(doc);
  expect(repo.history().single.documents,isEmpty);
  repo.remove(id);
  expect(repo.history(),isEmpty);
 });
}
