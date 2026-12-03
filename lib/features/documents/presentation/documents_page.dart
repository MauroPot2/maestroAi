import 'package:flutter/material.dart';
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
  Future<void> open(DidacticDocument doc,{String? id})async{
    await Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>DocumentEditor(initial:doc,id:id)));
    if(mounted)setState((){});
  }
  @override Widget build(BuildContext context){
    final repo=ref.watch(documentRepositoryProvider);
    final docs=repo?.all()??[];
    final templates=repo?.templates()??[];
    return Scaffold(appBar:AppBar(title:const Text('Schede e verifiche')),body:ListView(padding:const EdgeInsets.all(24),children:[
      const Text('Archivio locale delle bozze. Non inserire dati personali.'),
      FilledButton(onPressed:()=>open(DidacticDocument(title:'Nuova scheda',subject:'Generale',grade:3,instructions:'',blocks:const [DidacticBlock(kind:BlockKind.paragraph,text:'Nuovo contenuto')])),child:const Text('Crea documento manuale')),
      FilledButton.icon(onPressed:()async{final doc=await showMathGenerator(context);if(mounted&&doc!=null)await open(doc);},icon:const Icon(Icons.calculate_outlined),label:const Text('Genera esercizi di matematica')),
      if(templates.isNotEmpty)Text('Modelli personali',style:Theme.of(context).textTheme.titleLarge),
      for(final t in templates)Card(child:ListTile(leading:const Icon(Icons.copy_outlined),title:Text(t.document.title),subtitle:const Text('Crea una nuova bozza dal modello'),onTap:()=>open(t.document),trailing:IconButton(tooltip:'Elimina modello',icon:const Icon(Icons.delete_outline),onPressed:()async{final ok=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(title:const Text('Eliminare il modello?'),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),TextButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Elimina'))]));if(mounted&&ok==true){repo!.removeTemplate(t.id);setState((){});}}))),
      Text('Documenti salvati',style:Theme.of(context).textTheme.titleLarge),
      for(final item in docs)Card(child:ListTile(title:Text(item.document.title),subtitle:Text('${item.document.subject} · Classe ${item.document.grade}'),onTap:()=>open(item.document,id:item.id),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:()async{
        final ok=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(title:const Text('Eliminare la bozza?'),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),TextButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Elimina'))]));
        if(mounted&&ok==true){repo!.remove(item.id);setState((){});}
      }))),
    ]));
  }
}
