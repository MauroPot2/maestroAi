import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/lesson_repository.dart';

class WeekCalendar extends StatelessWidget {
  const WeekCalendar({required this.week,required this.lessons,required this.classLabels,required this.onOpen,this.onCreate,this.subjectColors=const {},super.key});
  final DateTime week;
  final List<Lesson> lessons;
  final Map<String,String> classLabels;
  final Map<String,int> subjectColors;
  int colorFor(String subject)=>subjectColors[subject]??colorIndex(subject);
  final void Function(Lesson) onOpen;
  final void Function(DateTime,int)? onCreate;
  static const days=['Lun','Mar','Mer','Gio','Ven','Sab','Dom'];
  static const palette=[Color(0xFFDCECE9),Color(0xFFE0E9FA),Color(0xFFF9E8D2),Color(0xFFEAE3F8),Color(0xFFF4E0E6),Color(0xFFE8EDD6)];
  static const inks=[Color(0xFF175A51),Color(0xFF284D89),Color(0xFF854C16),Color(0xFF60448B),Color(0xFF8A3658),Color(0xFF526227)];
  static int colorIndex(String subject)=>subject.trim().toLowerCase().codeUnits.fold<int>(0,(n,c)=>(n*31+c)%palette.length);
  @override Widget build(BuildContext context){
    final first=lessons.fold<int>(8,(n,l)=>math.min(n,l.start~/60));
    final last=lessons.fold<int>(17,(n,l)=>math.max(n,(l.end/60).ceil()));
    const scale=1.2;
    const gutter=58.0;
    final height=(last-first)*60*scale;
    final now=lessonDay(DateTime.now());
    final colors=Theme.of(context).colorScheme;
    return LayoutBuilder(builder:(context,c){
      final dayWidth=math.max(122.0,(c.maxWidth-gutter)/7);
      final width=gutter+dayWidth*7;
      return SingleChildScrollView(scrollDirection:Axis.horizontal,child:SizedBox(width:width,child:DecoratedBox(
        decoration:BoxDecoration(color:Colors.white,border:Border.all(color:colors.outlineVariant),borderRadius:BorderRadius.circular(12)),
        child:Column(children:[
          Row(children:[const SizedBox(width:gutter,height:60),for(var i=0;i<7;i++)
            SizedBox(width:dayWidth,height:60,child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
              Text(days[i],style:Theme.of(context).textTheme.labelMedium),
              Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:3),decoration:BoxDecoration(color:lessonDay(DateTime(week.year,week.month,week.day+i))==now?colors.primary:Colors.transparent,borderRadius:BorderRadius.circular(20)),child:Text('${DateTime(week.year,week.month,week.day+i).day}',style:TextStyle(fontSize:19,fontWeight:FontWeight.w700,color:lessonDay(DateTime(week.year,week.month,week.day+i))==now?colors.onPrimary:colors.onSurface))),
            ]))),
          ]),
          SizedBox(height:height,child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
            SizedBox(width:gutter,child:Stack(children:[for(var h=first;h<last;h++)Positioned(top:(h-first)*60*scale,left:6,child:Text(lessonTime(h*60),style:Theme.of(context).textTheme.labelSmall))])),
            for(var i=0;i<7;i++)SizedBox(width:dayWidth,height:height,child:Stack(clipBehavior:Clip.hardEdge,children:[
              for(var h=first;h<last;h++)Positioned(top:(h-first)*60*scale,left:0,right:0,height:60*scale,child:Material(color:Colors.transparent,child:InkWell(
                key:ValueKey('slot-$i-$h'),
                onTap:onCreate==null?null:()=>onCreate!(DateTime(week.year,week.month,week.day+i),h*60),
                child:DecoratedBox(decoration:BoxDecoration(border:Border(top:BorderSide(color:colors.outlineVariant),left:BorderSide(color:colors.outlineVariant))))))),
              for(final l in lessons.where((l)=>l.day==lessonDay(DateTime(week.year,week.month,week.day+i))&&l.status!=LessonStatus.cancelled))
                Positioned(top:(l.start-first*60)*scale+1,left:3,right:3,height:math.max(1.0,(l.end-l.start)*scale-2),child:Tooltip(
                  message:'${lessonTime(l.start)} – ${lessonTime(l.end)} · ${l.subject} · ${l.title}',
                  child:Material(color:palette[colorFor(l.subject)],borderRadius:BorderRadius.circular(7),clipBehavior:Clip.antiAlias,child:InkWell(
                    key:ValueKey('calendar-lesson-${l.id}'),onTap:()=>onOpen(l),
                    child:LayoutBuilder(builder:(context,c)=>Padding(padding:EdgeInsets.symmetric(horizontal:6,vertical:c.maxHeight>=40?4:0),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                      if(c.maxHeight>=48)Text('${lessonTime(l.start)}–${lessonTime(l.end)}',maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:10,color:inks[colorFor(l.subject)])),
                      if(c.maxHeight>=15)Expanded(child:Align(alignment:Alignment.topLeft,child:Text(l.title,maxLines:c.maxHeight>=70?2:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:12,fontWeight:FontWeight.w700,color:inks[colorFor(l.subject)])))),
                      if(c.maxHeight>=90)Text('${l.subject} · ${classLabels[l.classId]??''}',maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:11,color:inks[colorFor(l.subject)])),
                    ]))),
                  )),
                )),
            ])),
          ])),
        ]),
      )));
    });
  }
}
