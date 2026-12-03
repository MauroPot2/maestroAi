import 'package:flutter/material.dart';
import '../../../app/workspace_components.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/sqlite_rubric_repository.dart';
import '../domain/rubric.dart';
import 'rubric_view_model.dart';

class RubricPage extends ConsumerWidget {
  const RubricPage({super.key});
  Future<void> edit(BuildContext context,WidgetRef ref,SqliteRubricRepository repository,Rubric rubric) async {
    final values=rubric.levels.map((l)=>l.description).toList();
    var source=rubric.source;
    final ok=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(
      title:const Text('Nuova versione del prospetto demo'),
      content:SizedBox(width:600,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextFormField(initialValue:source,decoration:const InputDecoration(labelText:'Fonte del prospetto'),onChanged:(v)=>source=v),
        for(var i=0;i<values.length;i++) Padding(padding:const EdgeInsets.symmetric(vertical:8),child:TextFormField(
          initialValue:values[i],maxLines:3,decoration:InputDecoration(labelText:rubric.levels[i].judgment.label),onChanged:(v)=>values[i]=v)),
        const Text('Conferma solo criteri verificati. I giudizi già registrati conservano i loro descrittori.'),
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Salva nuova versione'))],
    ));
    if(!context.mounted||ok!=true)return;
    try {
      repository.saveVersion([for(var i=0;i<values.length;i++)RubricLevel(judgment:rubric.levels[i].judgment,description:values[i].trim())],source);
      ref.invalidate(rubricViewModelProvider);
    }catch(_){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Prospetto non valido')));}
  }
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rubric=ref.watch(rubricViewModelProvider);
    final repository=ref.watch(rubricRepositoryProvider);
    return Scaffold(appBar:AppBar(title:const Text('Prospetto dimostrativo'),leading:BackButton(onPressed:()=>context.go('/'))),
      body:WorkspaceContent(children:[
        WorkspaceSection(title:'Criteri di valutazione',icon:Icons.fact_check_outlined,subtitle:'I giudizi già salvati mantengono il descrittore della versione originale.',children:[
        Text('Versione ${rubric.version} · ${rubric.source}'),
        if(repository is SqliteRubricRepository) OutlinedButton(onPressed:()=>edit(context,ref,repository,rubric),child:const Text('Modifica descrittori')),
        ]),
        const SizedBox(height:12),
        for(final level in rubric.levels) Card(child:Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(level.judgment.label,style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700,color:Theme.of(context).colorScheme.primary)),const SizedBox(height:8),Text(level.description,style:const TextStyle(height:1.5))]))),
      ]));
  }
}
