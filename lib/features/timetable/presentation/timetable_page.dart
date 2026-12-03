import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../assessments/presentation/evaluation_view_model.dart';
import '../../school/data/sqlite_school_repository.dart';
import '../../lessons/data/lesson_repository.dart';
import '../../lessons/presentation/week_calendar.dart';
import '../data/timetable_repository.dart';

class TimetablePage extends ConsumerStatefulWidget {
  const TimetablePage({super.key});
  @override ConsumerState<TimetablePage> createState()=>_TimetablePageState();
}
class _TimetablePageState extends ConsumerState<TimetablePage>{
  static const days=['Lunedì','Martedì','Mercoledì','Giovedì','Venerdì','Sabato','Domenica'];
  DateTime week=DateTime(DateTime.now().year,DateTime.now().month,DateTime.now().day-DateTime.now().weekday+1);
  int tab=0;
  void run(VoidCallback action){
    try{action();setState((){});}
    catch(_){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Operazione non riuscita: controlla duplicati, sovrapposizioni e collegamenti esistenti.')));}
  }
  Future<void> subject(TimetableRepository repo,{TeacherSubject? original})async{
    var name=original?.name??'',objectives=original?.objectives??'',color=original?.color??0;
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(title:Text(original==null?'Nuova materia':'Modifica materia'),scrollable:true,content:SizedBox(width:480,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      TextFormField(initialValue:name,maxLength:100,decoration:const InputDecoration(labelText:'Nome materia',counterText:''),onChanged:(v)=>name=v),
      const SizedBox(height:16),const Text('Colore nel calendario'),const SizedBox(height:8),
      Wrap(spacing:8,children:[for(var i=0;i<WeekCalendar.palette.length;i++)ChoiceChip(label:Icon(color==i?Icons.check:Icons.circle,color:WeekCalendar.inks[i]),selected:color==i,backgroundColor:WeekCalendar.palette[i],selectedColor:WeekCalendar.palette[i],onSelected:(_)=>update(()=>color=i))]),
      const SizedBox(height:16),TextFormField(initialValue:objectives,maxLines:4,maxLength:4000,decoration:const InputDecoration(labelText:'Obiettivi generali',counterText:''),onChanged:(v)=>objectives=v),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Salva'))])));
    if(mounted&&ok==true)run(()=>repo.saveSubject(name,color,objectives,id:original?.id));
  }
  Future<void> assign(TimetableRepository repo,SqliteSchoolRepository school)async{
    final subjects=repo.subjects(),classes=school.classes().where((c)=>!c.archived).toList();
    if(subjects.isEmpty||classes.isEmpty)return;
    var cls=classes.first.id,sub=subjects.first.id;
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(title:const Text('Assegna materia alla classe'),scrollable:true,content:SizedBox(width:480,child:Column(mainAxisSize:MainAxisSize.min,children:[
      DropdownButtonFormField<String>(initialValue:cls,isExpanded:true,decoration:const InputDecoration(labelText:'Classe'),items:[for(final c in classes)DropdownMenuItem(value:c.id,child:Text('${c.label} · ${school.schools()[c.schoolId]} · ${c.year}',overflow:TextOverflow.ellipsis))],onChanged:(v)=>update(()=>cls=v!)),
      const SizedBox(height:16),DropdownButtonFormField<String>(initialValue:sub,isExpanded:true,decoration:const InputDecoration(labelText:'Materia'),items:[for(final s in subjects)DropdownMenuItem(value:s.id,child:Text(s.name))],onChanged:(v)=>update(()=>sub=v!)),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Assegna'))])));
    if(mounted&&ok==true)run(()=>repo.assign(cls,sub));
  }
  Future<void> slot(TimetableRepository repo,Map<String,String> labels,{TimetableSlot? original,DateTime? day,int? startAt})async{
    if(labels.isEmpty)return;
    var assignment=original?.assignmentId??labels.keys.first;
    var weekday=original?.weekday??day?.weekday??1,start=original?.start??startAt??480,end=original?.end??((startAt??480)+60);
    var from=original?.from??lessonDay(week),until=original?.until??lessonDay(DateTime(week.year,week.month,week.day+90));
    String? error;
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(title:Text(original==null?'Nuova fascia ricorrente':'Modifica fascia'),scrollable:true,content:SizedBox(width:520,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      DropdownButtonFormField<String>(initialValue:assignment,isExpanded:true,decoration:const InputDecoration(labelText:'Classe e materia'),items:[for(final e in labels.entries)DropdownMenuItem(value:e.key,child:Text(e.value,overflow:TextOverflow.ellipsis))],onChanged:(v)=>update(()=>assignment=v!)),
      const SizedBox(height:16),DropdownButtonFormField<int>(initialValue:weekday,decoration:const InputDecoration(labelText:'Giorno'),items:[for(var i=0;i<7;i++)DropdownMenuItem(value:i+1,child:Text(days[i]))],onChanged:(v)=>update(()=>weekday=v!)),
      const SizedBox(height:16),Wrap(spacing:8,runSpacing:8,children:[
        OutlinedButton(onPressed:()async{final t=await showTimePicker(context:ctx,initialTime:TimeOfDay(hour:start~/60,minute:start%60));if(t!=null&&ctx.mounted)update(()=>start=t.hour*60+t.minute);},child:Text('Inizio ${lessonTime(start)}')),
        OutlinedButton(onPressed:()async{final t=await showTimePicker(context:ctx,initialTime:TimeOfDay(hour:end==1440?23:end~/60,minute:end==1440?59:end%60));if(t!=null&&ctx.mounted)update(()=>end=t.hour*60+t.minute);},child:Text('Fine ${lessonTime(end)}')),
      ]),
      const SizedBox(height:16),const Text('Periodo di validità'),
      Wrap(spacing:8,runSpacing:8,children:[
        OutlinedButton(onPressed:()async{final d=await showDatePicker(context:ctx,initialDate:DateTime.parse(from),firstDate:DateTime(2000),lastDate:DateTime(2100));if(d!=null&&ctx.mounted)update(()=>from=lessonDay(d));},child:Text('Dal $from')),
        OutlinedButton(onPressed:()async{final d=await showDatePicker(context:ctx,initialDate:DateTime.parse(until),firstDate:DateTime(2000),lastDate:DateTime(2100));if(d!=null&&ctx.mounted)update(()=>until=lessonDay(d));},child:Text('Al $until')),
      ]),
      if(error!=null)Text(error!,style:TextStyle(color:Theme.of(ctx).colorScheme.error)),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Annulla')),FilledButton(onPressed:(){try{repo.saveSlot(TimetableSlot(id:original?.id??'',assignmentId:assignment,weekday:weekday,start:start,end:end,from:from,until:until));Navigator.pop(ctx,true);}catch(_){update(()=>error='Verifica date e sovrapposizioni. Se la fascia è già utilizzata, termina la validità e creane una nuova.');}},child:const Text('Salva'))])));
    if(mounted&&ok==true)setState((){});
  }
  Future<void> suspend(TimetableRepository repo)async{
    var date=week,reason='';
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(title:const Text('Sospendi lezioni ricorrenti'),scrollable:true,content:Column(mainAxisSize:MainAxisSize.min,children:[
      const Text('La sospensione vale per tutte le fasce di questa giornata. Le lezioni già salvate non vengono modificate.'),
      OutlinedButton(onPressed:()async{final d=await showDatePicker(context:ctx,initialDate:date,firstDate:DateTime(2000),lastDate:DateTime(2100));if(d!=null&&ctx.mounted)update(()=>date=d);},child:Text(lessonDay(date))),
      TextFormField(maxLength:200,decoration:const InputDecoration(labelText:'Motivo (festività, assenza...)'),onChanged:(v)=>reason=v),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Conferma'))])));
    if(mounted&&ok==true)run(()=>repo.suspend(lessonDay(date),reason));
  }
  Future<void> terminate(TimetableRepository repo,TimetableSlot s)async{
    final d=await showDatePicker(context:context,initialDate:DateTime.parse(s.until),firstDate:DateTime.parse(s.from),lastDate:DateTime.parse(s.until));
    if(mounted&&d!=null)run(()=>repo.endSlot(s.id,lessonDay(d)));
  }
  Future<void> confirm(String label,VoidCallback action)async{
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(label),content:const Text('Confermi la rimozione? I collegamenti già utilizzati non possono essere eliminati.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Elimina'))]));
    if(mounted&&ok==true)run(action);
  }
  @override Widget build(BuildContext context){
    final school=ref.watch(schoolRepositoryProvider);
    if(school is! SqliteSchoolRepository)return const Scaffold(body:Center(child:Text('Accedi a un profilo per gestire l’orario.')));
    final repo=TimetableRepository(school.database),subjects=repo.subjects(),assignments=repo.assignments(),slots=repo.slots();
    final classes={for(final c in school.classes())c.id:c};
    final names={for(final s in subjects)s.id:s};
    final labels={for(final a in assignments.where((a)=>classes[a.classId]?.archived==false))a.id:'${names[a.subjectId]!.name} · ${classes[a.classId]!.label} · ${school.schools()[classes[a.classId]!.schoolId]} · ${classes[a.classId]!.year}'};
    final byAssignment={for(final a in assignments)a.id:a};
    final visible=<Lesson>[];
    for(final s in slots.where((s)=>labels.containsKey(s.assignmentId))){
      final day=lessonDay(DateTime(week.year,week.month,week.day+s.weekday-1));
      if(day.compareTo(s.from)<0||day.compareTo(s.until)>0)continue;
      final a=byAssignment[s.assignmentId]!,m=names[a.subjectId]!;
      visible.add(Lesson(id:s.id,classId:a.classId,day:day,start:s.start,end:s.end,subject:m.name,title:'${m.name} · ${classes[a.classId]!.label}'));
    }
    final minutes=visible.fold<int>(0,(n,l)=>n+l.end-l.start);
    return Scaffold(appBar:AppBar(title:const Text('Il mio orario'),automaticallyImplyLeading:false),body:ListView(padding:const EdgeInsets.all(24),children:[
      const Text('Organizza materie, classi assegnate e fasce settimanali. Le fasce alimentano la programmazione didattica.'),
      const SizedBox(height:16),
      Wrap(spacing:8,runSpacing:8,children:[for(final e in [(0,'Orario'),(1,'Materie'),(2,'Assegnazioni'),(3,'Sospensioni')])ChoiceChip(label:Text(e.$2),selected:tab==e.$1,onSelected:(_)=>setState(()=>tab=e.$1))]),
      const SizedBox(height:16),
      if(tab==0)...[
        Wrap(spacing:8,runSpacing:8,crossAxisAlignment:WrapCrossAlignment.center,children:[
          IconButton(onPressed:()=>setState(()=>week=DateTime(week.year,week.month,week.day-7)),icon:const Icon(Icons.chevron_left),tooltip:'Settimana precedente'),
          Text('${lessonDay(week)} – ${lessonDay(DateTime(week.year,week.month,week.day+6))}'),
          IconButton(onPressed:()=>setState(()=>week=DateTime(week.year,week.month,week.day+7)),icon:const Icon(Icons.chevron_right),tooltip:'Settimana successiva'),
          FilledButton.icon(onPressed:labels.isEmpty?null:()=>slot(repo,labels),icon:const Icon(Icons.add),label:const Text('Nuova fascia')),
        ]),
        Text('Monte ore previsto: ${minutes~/60} h ${minutes%60} min'),
        if(labels.isEmpty)const Text('Crea una materia e assegnala a una classe per iniziare.'),
        const SizedBox(height:12),
        WeekCalendar(week:week,lessons:visible,classLabels:{for(final c in classes.values)c.id:c.label},subjectColors:{for(final s in subjects)s.name:s.color},onCreate:labels.isEmpty?null:(d,m)=>slot(repo,labels,day:d,startAt:m),onOpen:(l)=>slot(repo,labels,original:slots.singleWhere((s)=>s.id==l.id))),
        const SizedBox(height:16),Text('Tutte le fasce',style:Theme.of(context).textTheme.titleLarge),
        for(final s in slots)Card(child:ListTile(title:Text(labels[s.assignmentId]??'Assegnazione archiviata'),subtitle:Text('${days[s.weekday-1]} · ${lessonTime(s.start)}–${lessonTime(s.end)}\n${s.from} – ${s.until}'),trailing:PopupMenuButton<String>(onSelected:(v){if(v=='end'){terminate(repo,s);}else if(v=='delete'){confirm('Eliminare fascia?',()=>repo.removeSlot(s.id));}else if(labels.containsKey(s.assignmentId)){slot(repo,labels,original:s);}},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('Modifica')),PopupMenuItem(value:'end',child:Text('Termina validità')),PopupMenuItem(value:'delete',child:Text('Elimina'))]))),
      ],
      if(tab==1)...[
        FilledButton.icon(onPressed:()=>subject(repo),icon:const Icon(Icons.add),label:const Text('Nuova materia')),
        for(final s in subjects)Card(child:ListTile(leading:CircleAvatar(backgroundColor:WeekCalendar.palette[s.color],child:Icon(Icons.book_outlined,color:WeekCalendar.inks[s.color])),title:Text(s.name),subtitle:Text(s.objectives.isEmpty?'Nessun obiettivo generale':s.objectives,maxLines:2,overflow:TextOverflow.ellipsis),onTap:()=>subject(repo,original:s),trailing:IconButton(tooltip:'Elimina materia',onPressed:()=>confirm('Eliminare materia?',()=>repo.removeSubject(s.id)),icon:const Icon(Icons.delete_outline)))),
      ],
      if(tab==2)...[
        FilledButton.icon(onPressed:subjects.isEmpty||!classes.values.any((c)=>!c.archived)?null:()=>assign(repo,school),icon:const Icon(Icons.add),label:const Text('Assegna materia')),
        for(final a in assignments)Card(child:ListTile(title:Text(labels[a.id]??'${names[a.subjectId]?.name} · Classe archiviata'),trailing:IconButton(tooltip:'Rimuovi assegnazione',onPressed:()=>confirm('Rimuovere assegnazione?',()=>repo.removeAssignment(a.id)),icon:const Icon(Icons.delete_outline)))),
      ],
      if(tab==3)...[
        FilledButton.icon(onPressed:()=>suspend(repo),icon:const Icon(Icons.event_busy),label:const Text('Aggiungi sospensione')),
        for(final e in repo.exceptions())Card(child:ListTile(title:Text(e.reason),subtitle:Text('${e.day} · ${e.slotId==null?'Tutte le fasce':'Singola fascia'}'),trailing:IconButton(tooltip:'Rimuovi sospensione',onPressed:()=>confirm('Rimuovere sospensione?',()=>repo.removeException(e.id)),icon:const Icon(Icons.delete_outline)))),
      ],
    ]));
  }
}
