import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../assessments/presentation/evaluation_view_model.dart';
import '../data/sqlite_school_repository.dart';

class ClassesPage extends ConsumerStatefulWidget {
  const ClassesPage({this.archived=false,super.key});
  final bool archived;
  @override
  ConsumerState<ClassesPage> createState()=>_ClassesPageState();
}
class _ClassesPageState extends ConsumerState<ClassesPage> {
  String? year;
  void perform(VoidCallback action) {
    try {action(); setState((){});}
    catch (_) {ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Operazione non riuscita: controlla i dati e le classi già presenti.')));}
  }
  Future<void> newClass(SqliteSchoolRepository repo,String selected) async {
    var grade=1; var section='A';
    final ok=await showDialog<bool>(context:context,builder:(context)=>StatefulBuilder(builder:(context,update)=>AlertDialog(
      title:const Text('Nuova classe dimostrativa'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButton<int>(value:grade,items:[for(var i=1;i<=5;i++) DropdownMenuItem(value:i,child:Text('Classe $i'))],onChanged:(v)=>update(()=>grade=v!)),
        TextField(decoration:const InputDecoration(labelText:'Sezione'),onChanged:(v)=>section=v),
      ]),
      actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Crea'))],
    )));
    if(mounted && ok==true) perform(()=>repo.addClass(selected,grade,section));
  }
  Future<void> closeClass(SqliteSchoolRepository repo,String id,int grade) async {
    final roster=repo.students(id);
    final advancing=<String>{};
    final ok=await showDialog<bool>(context:context,builder:(context)=>StatefulBuilder(builder:(context,update)=>AlertDialog(
      title:const Text('Conferma chiusura della classe'),
      content:SizedBox(width:450,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(grade==5?'Archivia il percorso.':'Seleziona solo gli alunni già ammessi alla classe successiva. Gli altri restano nello storico, senza nuova iscrizione automatica.'),
        if(grade<5) for(final s in roster) CheckboxListTile(title:Text(s.alias),value:advancing.contains(s.id),onChanged:(v)=>update((){if(v==true){advancing.add(s.id);}else{advancing.remove(s.id);}})),
        const Text('Le valutazioni precedenti non verranno modificate.'),
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Chiudi e archivia'))],
    )));
    if(mounted && ok==true) perform(()=>repo.closeClass(id,advancing));
  }
  @override
  Widget build(BuildContext context) {
    final school=ref.watch(schoolRepositoryProvider);
    final repo=school is SqliteSchoolRepository?school:null;
    final years=repo?.years()??school.classes().map((c)=>c.year).toSet().toList();
    final selected=years.contains(year)?year:(years.isEmpty?null:years.first);
    final classes=school.classes().where((c)=>c.archived==widget.archived && (widget.archived||c.year==selected));
    return Scaffold(appBar:AppBar(title:Text(widget.archived?'Archivio storico':'Le mie classi'),automaticallyImplyLeading:false),
      body:ListView(padding:const EdgeInsets.all(24),children:[
        const Text('Solo dati dimostrativi. Non inserire informazioni personali.'),
        if(!widget.archived) ...[
          DropdownButton<String>(value:selected,items:[for(final y in years) DropdownMenuItem(value:y,child:Text(y))],onChanged:(v)=>setState(()=>year=v)),
          if(repo!=null) Wrap(spacing:12,children:[
            OutlinedButton(onPressed:()=>perform((){final y=int.parse((years.isEmpty?'2026':years.first.split('/').first))+1;final next='$y/${y+1}';repo.addYear(next);year=next;}),child:const Text('Aggiungi anno successivo')),
            FilledButton(onPressed:selected==null?null:()=>newClass(repo,selected),child:const Text('Nuova classe')),
          ]),
        ],
        for(final c in classes) Card(child:ExpansionTile(title:Text(c.label),subtitle:Text(c.year),children:[
          for(final s in school.students(c.id)) ListTile(title:Text(s.alias)),
          if(repo!=null && !widget.archived) Wrap(spacing:8,children:[
            OutlinedButton(onPressed:()=>perform(()=>repo.addDemoStudent(c.id)),child:const Text('Aggiungi alunno demo')),
            TextButton(onPressed:()=>closeClass(repo,c.id,c.grade),child:const Text('Chiudi anno per questa classe')),
          ]),
        ])),
        if(classes.isEmpty) const Text('Nessuna classe disponibile.'),
      ]));
  }
}
