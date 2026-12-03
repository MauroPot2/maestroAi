import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:maestro_ai/core/database/demo_database.dart';
import 'package:maestro_ai/features/timetable/data/timetable_repository.dart';
import 'package:maestro_ai/features/lessons/data/lesson_repository.dart';
void main(){
 test('recurring slots respect dates, overlap, suspension and saved lesson history',(){
  final db=DemoDatabase(sqlite3.openInMemory());addTearDown(db.close);
  final repo=TimetableRepository(db);
  final subject=repo.saveSubject('Italiano',0,'Lettura');
  final assignment=repo.assign('class-1',subject);
  final id=repo.saveSlot(TimetableSlot(assignmentId:assignment,weekday:1,start:480,end:540,from:'2026-12-01',until:'2027-01-31'));
  expect(()=>repo.saveSlot(TimetableSlot(assignmentId:assignment,weekday:1,start:500,end:560,from:'2026-12-01',until:'2027-01-31')),throwsStateError);
  final week=DateTime(2026,12,7);
  final suggestion=repo.suggestions(week).single;
  expect(suggestion.subject,'Italiano');
  expect(LessonRepository(db).week(week),isEmpty);
  repo.materialize(suggestion,const Lesson(classId:'class-1',day:'2026-12-07',start:480,end:540,subject:'Italiano',title:'Lettura svolta',status:LessonStatus.done));
  expect(repo.suggestions(week),isEmpty);
  expect(LessonRepository(db).history().single.title,'Lettura svolta');
  repo.suspend('2026-12-14','Sospensione');
  expect(repo.suggestions(DateTime(2026,12,14)),isEmpty);
  expect(repo.suggestions(DateTime(2026,12,21)),hasLength(1));
  repo.endSlot(id,'2026-12-20');
  expect(repo.suggestions(DateTime(2026,12,21)),isEmpty);
  expect(LessonRepository(db).history(),hasLength(1));
  expect(db.db.select('PRAGMA foreign_key_check'),isEmpty);
 });
}
