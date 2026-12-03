import 'package:flutter/material.dart';
import '../../../app/workspace_components.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../assessments/presentation/evaluation_view_model.dart';
import '../data/sqlite_school_repository.dart';

class ClassesPage extends ConsumerStatefulWidget {
  const ClassesPage({this.archived=false,super.key});
  final bool archived;
  @override ConsumerState<ClassesPage> createState()=>_ClassesPageState();
}
class _ClassesPageState extends ConsumerState<ClassesPage>{
  String? year,schoolId;
  String search='';
  void perform(VoidCallback action){
    try{action();setState((){});}
    catch(_){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Operazione non riuscita. Controlla dati, duplicati e archivio.')));}
  }
  Future<String?> ask(String title,String label,{String initial=''})async{
    var value=initial;
    return showDialog<String>(context:context,builder:(context)=>AlertDialog(title:Text(title),content:TextFormField(initialValue:initial,autofocus:true,maxLength:120,decoration:InputDecoration(labelText:label),onChanged:(v)=>value=v),actions:[
      TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Annulla')),
      FilledButton(onPressed:()=>Navigator.pop(context,value),child:const Text('Salva')),
    ]));
  }
  Future<bool> confirm(String title,String body)async=>(await showDialog<bool>(context:context,builder:(context)=>AlertDialog(title:Text(title),content:Text(body),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Conferma'))])))==true;
  Future<void> newClass(SqliteSchoolRepository repo,String selected,String institution)async{
    var grade=1;var section='A';
    final ok=await showDialog<bool>(context:context,builder:(context)=>StatefulBuilder(builder:(context,update)=>AlertDialog(title:const Text('Nuova classe'),scrollable:true,content:Column(mainAxisSize:MainAxisSize.min,children:[
      DropdownButton<int>(value:grade,items:[for(var i=1;i<=5;i++)DropdownMenuItem(value:i,child:Text('Classe $i'))],onChanged:(v)=>update(()=>grade=v!)),
      TextFormField(initialValue:section,maxLength:12,decoration:const InputDecoration(labelText:'Sezione'),onChanged:(v)=>section=v),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Crea'))])));
    if(mounted&&ok==true)perform(()=>repo.addClass(selected,grade,section,schoolId:institution));
  }
  Future<void> closeClass(SqliteSchoolRepository repo,String id,int grade)async{
    final roster=repo.activeStudents(id);final advancing=<String>{};
    final ok=await showDialog<bool>(context:context,builder:(context)=>StatefulBuilder(builder:(context,update)=>AlertDialog(title:const Text('Conferma chiusura della classe'),content:SizedBox(width:450,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      Text(grade==5?'Archivia il percorso.':'Seleziona solo gli alunni già ammessi alla classe successiva. Gli altri restano nello storico.'),
      if(grade<5)for(final s in roster)CheckboxListTile(title:Text(s.alias),value:advancing.contains(s.id),onChanged:(v)=>update((){if(v==true){advancing.add(s.id);}else{advancing.remove(s.id);}})),
      const Text('Le valutazioni precedenti non verranno modificate.'),
    ]))),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Chiudi e archivia'))])));
    if(mounted&&ok==true)perform(()=>repo.closeClass(id,advancing));
  }
  Future<void> periods(SqliteSchoolRepository repo,String institution,String selected)async{
    var (first,last)=repo.periodLabels(institution,selected);
    final ok=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(title:const Text('Etichette dei due periodi'),scrollable:true,content:Column(mainAxisSize:MainAxisSize.min,children:[
      TextFormField(initialValue:first,maxLength:60,decoration:const InputDecoration(labelText:'Primo periodo'),onChanged:(v)=>first=v),
      const SizedBox(height:16),
      TextFormField(initialValue:last,maxLength:60,decoration:const InputDecoration(labelText:'Periodo finale'),onChanged:(v)=>last=v),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Salva'))]));
    if(mounted&&ok==true)perform(()=>repo.setPeriodLabels(institution,selected,first,last));
  }
  Future<void> transfer(SqliteSchoolRepository repo,String student,String sourceId)async{
    final source=repo.classes().singleWhere((c)=>c.id==sourceId);
    final targets=repo.classes().where((c)=>!c.archived&&c.id!=sourceId&&c.year==source.year).toList();
    if(targets.isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Nessuna altra classe attiva nello stesso anno.')));return;}
    var selected=targets.first.id;
    final ok=await showDialog<bool>(context:context,builder:(context)=>StatefulBuilder(builder:(context,update)=>AlertDialog(title:const Text('Trasferisci alunno'),scrollable:true,content:Column(mainAxisSize:MainAxisSize.min,children:[
      const Text('Lo storico resta nella classe di origine. Verrà creata una nuova iscrizione.'),
      DropdownButton<String>(isExpanded:true,value:selected,items:[for(final c in targets)DropdownMenuItem(value:c.id,child:Text('${c.label} · ${repo.schools()[c.schoolId]}',overflow:TextOverflow.ellipsis))],onChanged:(v)=>update(()=>selected=v!)),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Trasferisci'))])));
    if(mounted&&ok==true)perform(()=>repo.transferStudent(student,selected));
  }
  @override Widget build(BuildContext context){
    final school=ref.watch(schoolRepositoryProvider);
    final repo=school is SqliteSchoolRepository?school:null;
    final institutions=repo?.schools()??{'demo-school':'Istituto di esempio'};
    if(institutions.isEmpty){
      return Scaffold(appBar:AppBar(title:Text(widget.archived?'Archivio storico':'Le mie classi'),automaticallyImplyLeading:false),body:WorkspaceContent(children:[
        WorkspaceSection(title:widget.archived?'Archivio vuoto':'Configura il tuo primo istituto',icon:Icons.school_outlined,children:[
          WorkspaceEmpty(title:'Nessun istituto presente',description:widget.archived?'Le classi archiviate saranno disponibili qui.':'Crea un istituto, aggiungi un anno scolastico e poi le tue classi.',icon:Icons.school_outlined),
          if(!widget.archived&&repo!=null)FilledButton.icon(onPressed:()async{final v=await ask('Nuovo istituto','Nome istituto');if(mounted&&v!=null)perform(()=>schoolId=repo.addSchool(v));},icon:const Icon(Icons.add),label:const Text('Crea istituto')),
        ]),
      ]));
    }
    final institution=institutions.containsKey(schoolId)?schoolId!:institutions.keys.first;
    final years=repo?.years()??school.classes().map((c)=>c.year).toSet().toList();
    final selected=years.contains(year)?year:(years.isEmpty?null:years.first);
    final classes=school.classes().where((c)=>c.archived==widget.archived&&c.schoolId==institution&&(widget.archived||c.year==selected)).toList();
    final evaluations=ref.watch(evaluationViewModelProvider);
    final evidence=ref.watch(evidenceViewModelProvider);
    final filtered=classes.where((c)=>search.isEmpty||c.label.toLowerCase().contains(search)||school.students(c.id).any((s)=>s.alias.toLowerCase().contains(search))).toList();
    return Scaffold(appBar:AppBar(title:Text(widget.archived?'Archivio storico':'Le mie classi'),automaticallyImplyLeading:false),body:WorkspaceContent(children:[
      WorkspaceSection(title:widget.archived?'Consulta lo storico':'Organizza le tue classi',icon:Icons.school_outlined,subtitle:'Seleziona l’istituto e l’anno scolastico per gestire le classi.',children:[
      DropdownButtonFormField<String>(key:ValueKey(institution),isExpanded:true,initialValue:institution,decoration:const InputDecoration(labelText:'Istituto'),items:[for(final e in institutions.entries)DropdownMenuItem(value:e.key,child:Text(e.value,overflow:TextOverflow.ellipsis))],onChanged:(v)=>setState(()=>schoolId=v)),
      if(!widget.archived)...[
        if(repo!=null)Wrap(spacing:8,runSpacing:8,children:[
          OutlinedButton(onPressed:()async{final v=await ask('Nuovo istituto','Nome istituto');if(mounted&&v!=null)perform(()=>schoolId=repo.addSchool(v));},child:const Text('Nuovo istituto')),
          TextButton(onPressed:()async{final v=await ask('Modifica istituto','Nome istituto',initial:institutions[institution]!);if(mounted&&v!=null)perform(()=>repo.renameSchool(institution,v));},child:const Text('Rinomina istituto')),
        ]),
        DropdownButtonFormField<String>(key:ValueKey(selected),isExpanded:true,initialValue:selected,decoration:const InputDecoration(labelText:'Anno scolastico'),items:[for(final y in years)DropdownMenuItem(value:y,child:Text(y))],onChanged:(v)=>setState(()=>year=v)),
        if(repo!=null)Wrap(spacing:8,runSpacing:8,children:[
          OutlinedButton(onPressed:()async{final v=await ask('Nuovo anno scolastico','AAAA/AAAA',initial:selected??'2026/2027');if(mounted&&v!=null)perform((){repo.addYear(v.trim());year=v.trim();});},child:const Text('Aggiungi anno')),
          FilledButton(onPressed:selected==null?null:()=>newClass(repo,selected,institution),child:const Text('Nuova classe')),
          OutlinedButton(onPressed:selected==null?null:()=>periods(repo,institution,selected),child:const Text('Periodi di valutazione')),
          OutlinedButton(onPressed:selected==null?null:()async{final v=await ask('Periodo aggiuntivo','Nome periodo');if(mounted&&v!=null)perform(()=>repo.addPeriod(institution,selected,v));},child:const Text('Aggiungi periodo')),
        ]),
      ],
      ]),
      const SizedBox(height:16),
      TextField(decoration:const InputDecoration(labelText:'Cerca alunno o classe',prefixIcon:Icon(Icons.search)),onChanged:(v)=>setState(()=>search=v.trim().toLowerCase())),
      const SizedBox(height:12),
      Text('${filtered.length} classi · ${filtered.fold<int>(0,(n,c)=>n+(repo?.activeStudents(c.id)??school.students(c.id)).length)} alunni attivi',style:Theme.of(context).textTheme.titleMedium),
      for(final c in filtered)Card(child:ExpansionTile(key:ValueKey(c.id),leading:const Icon(Icons.groups_outlined),title:Text(c.label,style:const TextStyle(fontWeight:FontWeight.w700)),subtitle:Text('${c.year} · ${school.students(c.id).length} iscrizioni'),children:[
        for(final s in school.students(c.id).where((s)=>search.isEmpty||c.label.toLowerCase().contains(search)||s.alias.toLowerCase().contains(search)))ExpansionTile(
          title:Text(s.alias),subtitle:repo?.hasExited(s.id)==true?const Text('Iscrizione chiusa'):null,
          children:[
            if(repo!=null&&!widget.archived&&!repo.hasExited(s.id))Wrap(spacing:8,runSpacing:8,children:[
              TextButton(onPressed:()async{final v=await ask('Modifica alunno','Nome e cognome',initial:s.alias);if(mounted&&v!=null)perform(()=>repo.renameStudent(s.id,v));},child:const Text('Modifica')),
              TextButton(onPressed:()=>transfer(repo,s.id,c.id),child:const Text('Trasferisci')),
              TextButton(onPressed:()async{final ok=await confirm('Chiudere iscrizione?','L’alunno non sarà più selezionabile per nuove valutazioni. Lo storico resta disponibile.');if(mounted&&ok)perform(()=>repo.exitStudent(s.id));},child:const Text('Chiudi iscrizione')),
            ]),
            for(final e in evaluations.where((e)=>e.studentId==s.id))ListTile(title:Text(e.subject),subtitle:Text('${repo?.periods(c.schoolId,c.year)[e.periodId]??e.periodId} · ${e.descriptor}'),trailing:Text(e.judgment.label)),
            for(final e in evidence.where((e)=>e.studentId==s.id))ListTile(title:Text(e.subject),subtitle:Text(e.observation)),
            if(!evaluations.any((e)=>e.studentId==s.id)&&!evidence.any((e)=>e.studentId==s.id))const ListTile(title:Text('Nessuna valutazione registrata')),
          ],
        ),
        if(repo!=null&&!widget.archived)Wrap(spacing:8,runSpacing:8,children:[
          OutlinedButton(onPressed:()async{final v=await ask('Nuovo alunno','Nome e cognome');if(mounted&&v!=null)perform(()=>repo.addStudent(c.id,v));},child:const Text('Aggiungi alunno')),
          TextButton(onPressed:()=>closeClass(repo,c.id,c.grade),child:const Text('Chiudi anno per questa classe')),
        ]),
      ])),
      if(filtered.isEmpty)WorkspaceEmpty(title:classes.isEmpty?'Nessuna classe disponibile':'Nessun risultato',description:classes.isEmpty?'Seleziona un altro anno o crea una classe.':'Prova un nome o una sezione diversa.',icon:Icons.groups_outlined),
    ]));
  }
}
