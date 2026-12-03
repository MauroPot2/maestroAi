import 'package:flutter/material.dart';
import '../../../app/workspace_components.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/didactic_document.dart';
import 'document_editor.dart';
import 'math_generator_dialog.dart';
import 'document_providers.dart';

class DocumentsPage extends ConsumerStatefulWidget{
  const DocumentsPage({super.key});
  @override ConsumerState<DocumentsPage> createState()=>_DocumentsPageState();
}
class _DocumentsPageState extends ConsumerState<DocumentsPage>{
  String search='';
  int? grade;
  bool templatesOnly=false;
  Future<void> open(DidacticDocument doc,{String? id})async{
    await Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>DocumentEditor(initial:doc,id:id)));
    if(mounted)setState((){});
  }
  @override Widget build(BuildContext context){
    final repo=ref.watch(documentRepositoryProvider);
    final docs=repo?.all()??[];
    final templates=repo?.templates()??[];
    bool matches(DidacticDocument d)=>(grade==null||d.grade==grade)&&('${d.title} ${d.subject}'.toLowerCase().contains(search));
    final visibleDocs=docs.where((d)=>matches(d.document)).toList();
    final visibleTemplates=templates.where((d)=>matches(d.document)).toList();
    return Scaffold(appBar:AppBar(title:const Text('Schede e verifiche')),body:WorkspaceContent(children:[
      WorkspaceSection(title:'Crea materiale',icon:Icons.note_add_outlined,children:[
      const Text('Archivio locale delle bozze. Non inserire dati personali.'),
      FilledButton(onPressed:()=>open(DidacticDocument(title:'Nuova scheda',subject:'Generale',grade:3,instructions:'',blocks:const [DidacticBlock(kind:BlockKind.paragraph,text:'Nuovo contenuto')])),child:const Text('Crea documento manuale')),
      FilledButton.icon(onPressed:()async{final doc=await showMathGenerator(context);if(mounted&&doc!=null)await open(doc);},icon:const Icon(Icons.calculate_outlined),label:const Text('Genera esercizi di matematica')),
      ]),
      const SizedBox(height:12),
      WorkspaceFields(children:[TextField(decoration:const InputDecoration(labelText:'Cerca titolo o materia',prefixIcon:Icon(Icons.search)),onChanged:(v)=>setState(()=>search=v.trim().toLowerCase())),DropdownButtonFormField<int>(initialValue:grade??0,decoration:const InputDecoration(labelText:'Classe'),items:[const DropdownMenuItem(value:0,child:Text('Tutte le classi')),for(var i=1;i<=5;i++)DropdownMenuItem(value:i,child:Text('Classe $iª'))],onChanged:(v)=>setState(()=>grade=v==0?null:v))]),
      const SizedBox(height:12),
      Wrap(spacing:8,children:[ChoiceChip(label:Text('Documenti (${visibleDocs.length})'),selected:!templatesOnly,onSelected:(_)=>setState(()=>templatesOnly=false)),ChoiceChip(label:Text('Modelli (${visibleTemplates.length})'),selected:templatesOnly,onSelected:(_)=>setState(()=>templatesOnly=true))]),
      if(templatesOnly&&visibleTemplates.isNotEmpty)Text('Modelli personali',style:Theme.of(context).textTheme.titleLarge),
      if(templatesOnly)for(final t in visibleTemplates)Card(child:ListTile(leading:const Icon(Icons.copy_outlined),title:Text(t.document.title),subtitle:const Text('Crea una nuova bozza dal modello'),onTap:()=>open(t.document),trailing:IconButton(tooltip:'Elimina modello',icon:const Icon(Icons.delete_outline),onPressed:()async{final ok=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(title:const Text('Eliminare il modello?'),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),TextButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Elimina'))]));if(mounted&&ok==true){repo!.removeTemplate(t.id);setState((){});}}))),
      if(!templatesOnly)Text('Documenti salvati',style:Theme.of(context).textTheme.titleLarge),
      if(!templatesOnly)for(final item in visibleDocs)Card(child:ListTile(title:Text(item.document.title),subtitle:Text('${item.document.subject} · Classe ${item.document.grade}'),onTap:()=>open(item.document,id:item.id),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:()async{
        final ok=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(title:const Text('Eliminare la bozza?'),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),TextButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Elimina'))]));
        if(mounted&&ok==true){repo!.remove(item.id);setState((){});}
      }))),
      if(templatesOnly?visibleTemplates.isEmpty:visibleDocs.isEmpty)const WorkspaceEmpty(title:'Nessun documento trovato',description:'Crea una scheda oppure modifica i filtri di ricerca.',icon:Icons.description_outlined),
    ]));
  }
}
