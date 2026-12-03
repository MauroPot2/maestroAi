import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/maestro_theme.dart';
import '../profiles/presentation/profile_session.dart';
import '../assessments/presentation/evaluation_view_model.dart';
import '../documents/presentation/document_providers.dart';
import '../school/data/sqlite_school_repository.dart';
import '../lessons/data/lesson_repository.dart';
import '../timetable/data/timetable_repository.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});
  static const modules = <(String,String,String,IconData)>[
    ('/classes','Le mie classi','Istituti, classi e alunni',Icons.groups_outlined),
    ('/evaluations','Valutazioni','Osservazioni e giudizi',Icons.assignment_outlined),
    ('/rubrics','Prospetti di valutazione','Descrittori e versioni',Icons.fact_check_outlined),
    ('/assistant','Assistente didattico AI','Genera materiale in locale',Icons.auto_awesome_outlined),
    ('/worksheets','Schede e verifiche','Documenti e modelli personali',Icons.description_outlined),
    ('/lessons','Programmazione','Calendario e attività svolte',Icons.calendar_month_outlined),
    ('/timetable','Il mio orario','Materie, classi e orario ricorrente',Icons.schedule_outlined),
    ('/archive','Archivio storico','Classi e valutazioni precedenti',Icons.archive_outlined),
  ];
  @override Widget build(BuildContext context,WidgetRef ref){
    final session=ref.watch(profileSessionProvider);
    final school=ref.watch(schoolRepositoryProvider);
    final active=school.classes().where((c)=>!c.archived).toList();
    final sqlite=school is SqliteSchoolRepository?school:null;
    final count=active.fold<int>(0,(n,c)=>n+(sqlite?.activeStudents(c.id)??school.students(c.id)).length);
    final docs=ref.watch(documentRepositoryProvider)?.all()??[];
    final now=DateTime.now();
    final monday=DateTime(now.year,now.month,now.day-now.weekday+1);
    final upcoming=sqlite==null?<Lesson>[]:[...LessonRepository(sqlite.database).week(monday),...TimetableRepository(sqlite.database).suggestions(monday)].where((l)=>l.day==lessonDay(now)&&l.status!=LessonStatus.cancelled).toList();
    return Scaffold(body:LayoutBuilder(builder:(context,c){
      final columns=c.maxWidth>=960?3:c.maxWidth>=540?2:1;
      final width=(c.maxWidth-48-(columns-1)*12)/columns;
      return ListView(key:const ValueKey('dashboard-scroll'),padding:const EdgeInsets.all(24),children:[
        Text('Area di lavoro',style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.w700)),
        Text(session==null?'Il tuo spazio didattico locale':'Bentornato, ${session.name}',style:Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height:18),
        Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:MaestroTheme.navy,borderRadius:BorderRadius.circular(16)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('Prepara la prossima lezione',style:TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.w700)),
          const SizedBox(height:6),const Text('Crea materiale didattico, anche senza una classe.',style:TextStyle(color:Color(0xFFD1E2E6))),
          const SizedBox(height:16),Wrap(spacing:10,runSpacing:10,children:[
            FilledButton.icon(onPressed:()=>context.go('/worksheets'),icon:const Icon(Icons.note_add_outlined),label:const Text('Nuova scheda')),
            FilledButton.tonalIcon(onPressed:()=>context.go('/assistant'),icon:const Icon(Icons.auto_awesome),label:const Text('Assistente AI')),
          ]),
        ])),
        const SizedBox(height:16),
        Wrap(spacing:12,runSpacing:10,children:[
          for(final item in [('Classi attive',active.length,Icons.groups_outlined),('Alunni attivi',count,Icons.person_outline),('Documenti',docs.length,Icons.description_outlined)])
            SizedBox(width:width,child:Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(item.$3,color:MaestroTheme.teal),const SizedBox(height:8),Text('${item.$2}',style:Theme.of(context).textTheme.headlineMedium),Text(item.$1)])))),
        ]),
        const SizedBox(height:16),
        Text('Oggi',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w700)),
        Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          if(upcoming.isEmpty)const Text('Nessuna lezione in programma oggi.'),
          for(final l in upcoming)ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.schedule),title:Text(l.title),subtitle:Text('${lessonTime(l.start)} – ${lessonTime(l.end)} · ${l.subject}')),
          TextButton(onPressed:()=>context.go('/lessons'),child:const Text('Apri programmazione')),
        ]))),
        const SizedBox(height:16),
        Text('Strumenti di lavoro',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w700)),
        Wrap(spacing:12,runSpacing:8,children:[
          for(final m in modules)SizedBox(width:width,child:Card(clipBehavior:Clip.antiAlias,child:InkWell(key:ValueKey('home-${m.$1}'),onTap:()=>context.go(m.$1),child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(m.$4,color:MaestroTheme.teal),const SizedBox(height:10),Text(m.$2,style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700)),Text(m.$3)]))))),
        ]),
        const SizedBox(height:16),
        const Card(child:ListTile(leading:Icon(Icons.info_outline),title:Text('Utilizzo dell’archivio'),subtitle:Text('Questa versione è destinata alle prove. Utilizza dati di esempio, non dati personali degli alunni.'))),
      ]);
    }));
  }
}
