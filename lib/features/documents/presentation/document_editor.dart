import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_selector/file_selector.dart';
import 'package:printing/printing.dart';
import '../../assistant/data/ollama_client.dart';
import '../domain/didactic_document.dart';
import '../domain/math_generator.dart';
import '../data/document_export.dart';
import 'document_providers.dart';

class DocumentEditor extends ConsumerStatefulWidget {
  const DocumentEditor({required this.initial,this.id,this.regenerate,super.key});
  final DidacticDocument initial;
  final String? id;
  final Future<DidacticBlock> Function(DidacticBlock)? regenerate;
  @override ConsumerState<DocumentEditor> createState()=>_DocumentEditorState();
}
class _DocumentEditorState extends ConsumerState<DocumentEditor>{
  late final title=TextEditingController(text:widget.initial.title);
  late final instructions=TextEditingController(text:widget.initial.instructions);
  late final blocks=widget.initial.blocks.toList();
  late String? id=widget.id;
  bool teacher=false,busy=false,reviewed=false;
  late bool dirty=widget.id==null;
  bool get mathErrors=>blocks.any((b)=>MathCheck.correct(b)==false);
  String? message;
  @override void dispose(){title.dispose();instructions.dispose();super.dispose();}
  DidacticDocument document()=>DidacticDocument.decode(DidacticDocument(title:title.text,subject:widget.initial.subject,grade:widget.initial.grade,instructions:instructions.text,blocks:blocks).encode());
  void changed(){setState((){dirty=true;reviewed=false;});}
  Future<void> edit(int? index)async{
    final original=index==null?const DidacticBlock(kind:BlockKind.openQuestion,text:'',answer:''):blocks[index];
    var kind=original.kind,text=original.text,answer=original.answer,options=original.options.join('\n'),points=original.points.toString();
    final result=await showDialog<DidacticBlock>(context:context,builder:(context)=>StatefulBuilder(builder:(context,update)=>AlertDialog(title:const Text('Modifica blocco'),
      content:SizedBox(width:560,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButton<BlockKind>(value:kind,items:[for(final k in BlockKind.values)DropdownMenuItem(value:k,child:Text(k.label))],onChanged:(v)=>update(()=>kind=v!)),
        TextFormField(initialValue:text,maxLines:4,decoration:const InputDecoration(labelText:'Contenuto'),onChanged:(v)=>text=v),
        if(kind!=BlockKind.paragraph&&kind!=BlockKind.table)TextFormField(initialValue:answer,decoration:const InputDecoration(labelText:'Soluzione (Vero/Falso per le affermazioni)'),onChanged:(v)=>answer=v),
        if(kind==BlockKind.multipleChoice)TextFormField(initialValue:options,maxLines:4,decoration:const InputDecoration(labelText:'Opzioni, una per riga'),onChanged:(v)=>options=v),
        TextFormField(initialValue:points,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Punti'),onChanged:(v)=>points=v),
      ]))),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Annulla')),FilledButton(onPressed:(){
        try{
          final b=DidacticBlock.fromJson({'kind':kind.name,'text':text,'answer':kind==BlockKind.paragraph||kind==BlockKind.table?'':answer,'options':kind==BlockKind.multipleChoice?options.split('\n').where((v)=>v.trim().isNotEmpty).toList():<String>[],'points':int.parse(points)});
          Navigator.pop(context,b);
        }catch(_){ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content:Text('Controlla contenuto, opzioni e soluzione.')));}
      },child:const Text('Conferma'))])));
    if(!mounted||result==null)return;
    if(index==null){blocks.add(result);}else{blocks[index]=result;}changed();
  }
  Future<void> regenerate(int i)async{
    final callback=widget.regenerate;if(callback==null)return;
    setState(()=>busy=true);
    try{final result=await callback(blocks[i]);if(mounted){blocks[i]=result;changed();}}
    catch(e){if(mounted)setState(()=>message=e is OllamaFailure?e.message:'Rigenerazione non riuscita.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> action(String kind)async{
    setState(()=>busy=true);
    try{
      final doc=document();
      if(['pdf','docx','print'].contains(kind)&&mathErrors)throw StateError('Correggere le soluzioni matematiche');
      if(kind=='save'||kind=='duplicate'){
        final repo=ref.read(documentRepositoryProvider);
        if(repo==null)throw StateError('Archivio non disponibile');
        id=repo.save(doc,id:kind=='duplicate'?null:id);dirty=false;
        message='Bozza salvata nell’archivio.';
      }else if(kind=='print'){
        await Printing.layoutPdf(onLayout:(_)=>DocumentExport.pdf(doc,teacher));
      }else if(kind=='preview'){
        await Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>Scaffold(appBar:AppBar(title:const Text('Anteprima A4')),body:PdfPreview(build:(_)=>DocumentExport.pdf(doc,teacher),canChangePageFormat:false,canChangeOrientation:false,allowPrinting:false,allowSharing:false))));
      }else{
        final extension=kind=='pdf'?'pdf':'docx';
        final location=await getSaveLocation(suggestedName:'scheda-${teacher?"docente":"alunno"}.$extension',acceptedTypeGroups:[XTypeGroup(label:extension,extensions:[extension])]);
        if(location!=null){
          final bytes=kind=='pdf'?await DocumentExport.pdf(doc,teacher):DocumentExport.docx(doc,teacher);
          await File(location.path).writeAsBytes(bytes,flush:true);message='Documento esportato.';
        }
      }
    }catch(_){message='Operazione non riuscita. Controlla il documento e i permessi.';}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>PopScope(canPop:!busy&&!dirty,onPopInvokedWithResult:(didPop,_)async{
    if(didPop||busy||!dirty)return;
    final discard=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(title:const Text('Uscire senza salvare?'),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Resta')),TextButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Esci'))]));
    if(mounted&&discard==true){setState(()=>dirty=false);WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)Navigator.pop(context);});}
  },child:Scaffold(appBar:AppBar(title:const Text('Editor didattico')),body:ListView(padding:const EdgeInsets.all(24),children:[
    const Text('Bozza didattica: verificare contenuti e soluzioni. Non inserire dati personali.'),
    TextField(controller:title,enabled:!busy,decoration:const InputDecoration(labelText:'Titolo'),onChanged:(_)=>changed()),
    TextField(controller:instructions,enabled:!busy,maxLines:2,decoration:const InputDecoration(labelText:'Consegna generale'),onChanged:(_)=>changed()),
    SwitchListTile(value:teacher,onChanged:busy?null:(v)=>setState(()=>teacher=v),title:const Text('Visualizza soluzioni docente')),
    for(var i=0;i<blocks.length;i++)Card(child:ListTile(
      title:Text('${i+1}. ${blocks[i].text}'),
      subtitle:Text([blocks[i].kind.label,if(teacher&&MathCheck.correct(blocks[i])==false)'Soluzione errata: risultato atteso ${MathCheck.expected(blocks[i].text)}',if(teacher&&blocks[i].kind==BlockKind.calculation&&MathCheck.correct(blocks[i])==null)'Calcolo da verificare manualmente',...blocks[i].options,if(teacher&&blocks[i].answer.isNotEmpty)'Soluzione: ${blocks[i].answer}'].join('\n')),
      trailing:PopupMenuButton<String>(enabled:!busy,onSelected:(v){
        if(v=='edit'){edit(i);}else if(v=='regen'){regenerate(i);}else if(v=='delete'){blocks.removeAt(i);changed();}else if(v=='up'&&i>0){final b=blocks.removeAt(i);blocks.insert(i-1,b);changed();}else if(v=='down'&&i<blocks.length-1){final b=blocks.removeAt(i);blocks.insert(i+1,b);changed();}
      },itemBuilder:(_)=>[
        const PopupMenuItem(value:'edit',child:Text('Modifica')),
        if(widget.regenerate!=null)const PopupMenuItem(value:'regen',child:Text('Rigenera')),
        if(i>0)const PopupMenuItem(value:'up',child:Text('Sposta su')),
        if(i<blocks.length-1)const PopupMenuItem(value:'down',child:Text('Sposta giù')),
        const PopupMenuItem(value:'delete',child:Text('Elimina')),
      ]))),
    OutlinedButton(onPressed:busy?null:()=>edit(null),child:const Text('Aggiungi blocco')),
    if(mathErrors)const Text('Correggi le soluzioni matematiche errate prima di esportare.'),
    CheckboxListTile(value:reviewed,onChanged:busy?null:(v)=>setState(()=>reviewed=v??false),title:const Text('Ho verificato contenuti e soluzioni')),
    Wrap(spacing:8,runSpacing:8,children:[
      for(final entry in {'save':'Salva bozza','duplicate':'Duplica','preview':'Anteprima A4','pdf':'Esporta PDF','docx':'Esporta Word','print':'Stampa'}.entries)
        FilledButton(onPressed:busy||((!reviewed||mathErrors)&&['pdf','docx','print'].contains(entry.key))?null:()=>action(entry.key),child:Text(entry.value)),
    ]),
    if(busy)const LinearProgressIndicator(),
    if(message!=null)Text(message!),
  ])));
}
