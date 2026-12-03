import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../assessments/presentation/evaluation_view_model.dart';
import '../../school/data/sqlite_school_repository.dart';
import '../../documents/presentation/document_providers.dart';
import '../../documents/presentation/document_editor.dart';
import '../data/lesson_repository.dart';
import 'week_calendar.dart';
import '../../timetable/data/timetable_repository.dart';

class LessonsPage extends ConsumerStatefulWidget{
  const LessonsPage({super.key});
  @override ConsumerState<LessonsPage> createState()=>_LessonsPageState();
}
class _LessonsPageState extends ConsumerState<LessonsPage>{
  static DateTime monday(DateTime d)=>DateTime(d.year,d.month,d.day-d.weekday+1);
  DateTime week=monday(DateTime.now());
  String? classFilter;
  bool history=false;
  bool calendar=true;
  static const weekdays=['Lunedì','Martedì','Mercoledì','Giovedì','Venerdì','Sabato','Domenica'];
  Future<void> edit(LessonRepository repo,SqliteSchoolRepository school,{Lesson? original,DateTime? day,int? startAt})async{
    final classes=school.classes().where((c)=>!c.archived).toList();
    if(classes.isEmpty)return;
    if(original!=null&&!classes.any((c)=>c.id==original.classId))return;
    final docs=ref.read(documentRepositoryProvider)?.all()??[];
    final timetable=TimetableRepository(school.database);
    final suggested=original?.id.startsWith('slot:')??false;
    var cls=original?.classId??(classes.any((c)=>c.id==classFilter)?classFilter!:classes.first.id);
    var date=DateTime.parse(original?.day??lessonDay(day??week));
    var start=original?.start??startAt??480,end=original?.end??((startAt??480)+60);
    String? formError;
    var title=original?.title??'',subject=original?.subject??'Italiano',objectives=original?.objectives??'',activities=original?.activities??'',notes=original?.notes??'';
    var status=original?.status??LessonStatus.planned;
    final links=<String>{...?original?.documents};
    final result=await showDialog<Lesson>(context:context,builder:(context)=>StatefulBuilder(builder:(context,update)=>AlertDialog(
      title:Text(original==null?'Nuova lezione':'Modifica lezione'),
      insetPadding:const EdgeInsets.symmetric(horizontal:20,vertical:20),
      scrollable:true,
      content:SizedBox(width:680,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        DropdownButton<String>(isExpanded:true,value:cls,items:[for(final c in classes)DropdownMenuItem(value:c.id,child:Text('${c.label} · ${school.schools()[c.schoolId]} · ${c.year}',overflow:TextOverflow.ellipsis))],onChanged:(v)=>update(()=>cls=v!)),
        const SizedBox(height:16),
        OutlinedButton.icon(icon:const Icon(Icons.calendar_today),label:Text(lessonDay(date)),onPressed:()async{
          final d=await showDatePicker(context:context,initialDate:date,firstDate:DateTime(2000),lastDate:DateTime(2100));
          if(d!=null&&context.mounted)update(()=>date=d);
        }),
        const SizedBox(height:12),
        Wrap(spacing:8,runSpacing:8,children:[
          OutlinedButton(onPressed:()async{final t=await showTimePicker(context:context,initialTime:TimeOfDay(hour:start~/60,minute:start%60));if(t!=null&&context.mounted)update(()=>start=t.hour*60+t.minute);},child:Text('Inizio ${lessonTime(start)}')),
          OutlinedButton(onPressed:()async{final t=await showTimePicker(context:context,initialTime:TimeOfDay(hour:end==1440?23:end~/60,minute:end==1440?59:end%60));if(t!=null&&context.mounted)update(()=>end=t.hour*60+t.minute);},child:Text('Fine ${lessonTime(end)}')),
        ]),
        const SizedBox(height:20),
        TextFormField(initialValue:subject,maxLength:100,decoration:const InputDecoration(counterText:'',labelText:'Disciplina'),onChanged:(v)=>subject=v),
        const SizedBox(height:16),
        TextFormField(initialValue:title,maxLength:160,decoration:const InputDecoration(counterText:'',labelText:'Titolo lezione'),onChanged:(v)=>title=v),
        const SizedBox(height:24),
        Text('Contenuti didattici',style:Theme.of(context).textTheme.titleMedium),
        const SizedBox(height:12),
        TextFormField(initialValue:objectives,maxLines:3,maxLength:4000,decoration:const InputDecoration(counterText:'',labelText:'Obiettivi didattici'),onChanged:(v)=>objectives=v),
        const SizedBox(height:16),
        TextFormField(initialValue:activities,maxLines:3,maxLength:4000,decoration:const InputDecoration(counterText:'',labelText:'Attività previste'),onChanged:(v)=>activities=v),
        const SizedBox(height:20),
        DropdownButton<LessonStatus>(value:status,items:const [DropdownMenuItem(value:LessonStatus.planned,child:Text('Pianificata')),DropdownMenuItem(value:LessonStatus.done,child:Text('Svolta')),DropdownMenuItem(value:LessonStatus.cancelled,child:Text('Annullata'))],onChanged:(v)=>update(()=>status=v!)),
        const SizedBox(height:16),
        TextFormField(initialValue:notes,maxLines:3,maxLength:4000,decoration:const InputDecoration(counterText:'',labelText:'Registro attività svolte / note'),onChanged:(v)=>notes=v),
        const SizedBox(height:20),
        Text('Documenti collegati',style:Theme.of(context).textTheme.titleMedium),
        if(docs.isEmpty)const Text('Nessuna scheda salvata.'),
        for(final d in docs)CheckboxListTile(value:links.contains(d.id),title:Text(d.document.title),subtitle:Text('${d.document.subject} · Classe ${d.document.grade}'),onChanged:(v)=>update(()=>v==true?links.add(d.id):links.remove(d.id))),
        if(formError!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text(formError!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Annulla')),FilledButton(onPressed:(){
        if(title.trim().isEmpty||subject.trim().isEmpty||start>=end){update(()=>formError='Inserisci titolo, disciplina e un orario valido.');return;}
        final candidate=Lesson(id:suggested?'':original?.id??'',classId:cls,day:lessonDay(date),start:start,end:end,subject:subject,title:title,objectives:objectives,activities:activities,notes:notes,status:status,documents:links.toList());
        try{if(suggested){timetable.materialize(original!,candidate);}else{repo.save(candidate);}Navigator.pop(context,candidate);}
        catch(_){update(()=>formError='Impossibile salvare. Verifica gli orari, eventuali sovrapposizioni e la classe.');}
      },child:const Text('Salva'))],
    )));
    if(!mounted||result==null)return;
    setState(()=>week=monday(DateTime.parse(result.day)));
  }
  Future<void> remove(LessonRepository repo,Lesson l)async{
    final ok=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(title:const Text('Eliminare la lezione?'),content:const Text('La lezione sarà rimossa, le schede collegate rimarranno in archivio.'),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Elimina'))]));
    if(!mounted||ok!=true)return;
    try{if(l.id.startsWith('slot:')){TimetableRepository(repo.database).skip(l);}else{repo.remove(l.id);}setState((){});}
    catch(_){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Eliminazione non riuscita.')));}
  }
  @override Widget build(BuildContext context){
    final school=ref.watch(schoolRepositoryProvider);
    if(school is! SqliteSchoolRepository)return const Scaffold(body:Center(child:Text('Accedi a un profilo per pianificare le lezioni.')));
    final repo=LessonRepository(school.database);
    final classes=school.classes();
    final selected=classes.any((c)=>c.id==classFilter)?classFilter:null;
    final timetable=TimetableRepository(school.database);
    final lessons=history?repo.history(classId:selected):[...repo.week(week,classId:selected),...timetable.suggestions(week,classId:selected)]..sort((a,b){final d=a.day.compareTo(b.day);return d==0?a.start.compareTo(b.start):d;});
    final docs=ref.watch(documentRepositoryProvider)?.all()??[];
    Widget card(Lesson l){
      final c=classes.firstWhere((c)=>c.id==l.classId);
      return Card(child:ExpansionTile(title:Text('${lessonTime(l.start)}–${lessonTime(l.end)} · ${l.title}'),subtitle:Text('${history?l.day+' · ':''}${c.label} · ${l.subject} · ${switch(l.status){LessonStatus.planned=>'Pianificata',LessonStatus.done=>'Svolta',LessonStatus.cancelled=>'Annullata'}}'),children:[
        if(l.objectives.isNotEmpty)ListTile(title:const Text('Obiettivi'),subtitle:Text(l.objectives)),
        if(l.activities.isNotEmpty)ListTile(title:const Text('Attività previste'),subtitle:Text(l.activities)),
        if(l.notes.isNotEmpty)ListTile(title:const Text('Registro attività'),subtitle:Text(l.notes)),
        for(final d in docs.where((d)=>l.documents.contains(d.id)))ListTile(leading:const Icon(Icons.description_outlined),title:Text(d.document.title),onTap:()async{await Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>DocumentEditor(initial:d.document,id:d.id)));if(mounted)setState((){});}),
        if(!c.archived)Wrap(spacing:8,children:[TextButton(onPressed:()=>edit(repo,school,original:l),child:const Text('Modifica')),TextButton(onPressed:()=>remove(repo,l),child:const Text('Elimina'))]),
      ]));
    }
    return Scaffold(appBar:AppBar(title:const Text('Programmazione didattica'),automaticallyImplyLeading:false),body:ListView(padding:const EdgeInsets.all(24),children:[
      const Text('Calendario personale del docente. Utilizzare solo dati fittizi durante il collaudo.'),
      SegmentedButton<bool>(segments:const [ButtonSegment(value:false,label:Text('Settimana'),icon:Icon(Icons.calendar_view_week)),ButtonSegment(value:true,label:Text('Registro attività'),icon:Icon(Icons.history))],selected:{history},onSelectionChanged:(v)=>setState(()=>history=v.first)),
      DropdownButton<String>(isExpanded:true,value:selected??'',items:[const DropdownMenuItem(value:'',child:Text('Tutte le classi')),for(final c in classes)DropdownMenuItem(value:c.id,child:Text('${c.label} · ${school.schools()[c.schoolId]} · ${c.year}',overflow:TextOverflow.ellipsis))],onChanged:(v)=>setState(()=>classFilter=v==''?null:v)),
      if(!history)...[
        Wrap(crossAxisAlignment:WrapCrossAlignment.center,spacing:8,children:[
          IconButton(tooltip:'Settimana precedente',onPressed:()=>setState(()=>week=DateTime(week.year,week.month,week.day-7)),icon:const Icon(Icons.chevron_left)),
          Text('${lessonDay(week)} – ${lessonDay(DateTime(week.year,week.month,week.day+6))}'),
          IconButton(tooltip:'Settimana successiva',onPressed:()=>setState(()=>week=DateTime(week.year,week.month,week.day+7)),icon:const Icon(Icons.chevron_right)),
          TextButton(onPressed:()=>setState(()=>week=monday(DateTime.now())),child:const Text('Oggi')),
          OutlinedButton.icon(onPressed:()=>setState(()=>calendar=!calendar),icon:Icon(calendar?Icons.view_agenda_outlined:Icons.calendar_view_week),label:Text(calendar?'Elenco':'Calendario')),
          FilledButton.icon(onPressed:classes.any((c)=>!c.archived)?()=>edit(repo,school,day:week):null,icon:const Icon(Icons.add),label:const Text('Nuova lezione')),
        ]),
        if(calendar)...[
          const SizedBox(height:12),
          WeekCalendar(week:week,lessons:lessons,subjectColors:{for(final s in timetable.subjects())s.name:s.color},classLabels:{for(final c in classes)c.id:c.label},onCreate:classes.any((c)=>!c.archived)?(day,start)=>edit(repo,school,day:day,startAt:start):null,onOpen:(l)async{
            await showDialog<void>(context:context,builder:(dialog)=>AlertDialog(title:Text(l.title),scrollable:true,content:SizedBox(width:520,child:card(l)),actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const Text('Chiudi'))]));
            if(mounted)setState((){});
          }),
          if(lessons.any((l)=>l.status==LessonStatus.cancelled))const Padding(padding:EdgeInsets.only(top:12),child:Text('Le lezioni annullate sono consultabili nella vista Elenco.')),
        ]else for(var i=0;i<7;i++)...[
          Row(children:[Expanded(child:Text('${weekdays[i]} · ${lessonDay(DateTime(week.year,week.month,week.day+i))}',style:Theme.of(context).textTheme.titleMedium)),IconButton(tooltip:'Aggiungi lezione',onPressed:classes.any((c)=>!c.archived)?()=>edit(repo,school,day:DateTime(week.year,week.month,week.day+i)):null,icon:const Icon(Icons.add))]),
          for(final l in lessons.where((l)=>l.day==lessonDay(DateTime(week.year,week.month,week.day+i))))card(l),
          if(!lessons.any((l)=>l.day==lessonDay(DateTime(week.year,week.month,week.day+i))))const Padding(padding:EdgeInsets.only(bottom:12),child:Text('Nessuna lezione')),
        ],
      ]else...[
        for(final l in lessons)card(l),
        if(lessons.isEmpty)const Text('Nessuna attività svolta registrata.'),
      ],
    ]));
  }
}
