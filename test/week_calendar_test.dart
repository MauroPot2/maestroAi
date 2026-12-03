import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maestro_ai/features/lessons/data/lesson_repository.dart';
import 'package:maestro_ai/features/lessons/presentation/week_calendar.dart';
void main(){
 testWidgets('calendar renders short lessons and opens slots at narrow width',(tester)async{
  await tester.binding.setSurfaceSize(const Size(720,650));
  addTearDown(()=>tester.binding.setSurfaceSize(null));
  int? selected;
  String? opened;
  await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:WeekCalendar(
    week:DateTime(2026,12,7),
    lessons:const [Lesson(id:'a',classId:'c',day:'2026-12-07',start:480,end:490,subject:'Italiano',title:'Titolo lungo di prova')],
    classLabels:const {'c':'3 A'},onOpen:(l)=>opened=l.id,onCreate:(_,m)=>selected=m,
  )))));
  await tester.pumpAndSettle();
  expect(tester.takeException(),isNull);
  await tester.tap(find.byKey(const ValueKey('calendar-lesson-a')));
  expect(opened,'a');
  await tester.tap(find.byKey(const ValueKey('slot-0-9')));
  expect(selected,540);
 });
}
