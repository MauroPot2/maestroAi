import 'package:flutter/material.dart';
import '../domain/didactic_document.dart';
import '../domain/math_generator.dart';

Future<DidacticDocument?> showMathGenerator(BuildContext context)=>showDialog<DidacticDocument>(context:context,builder:(_)=>const _MathDialog());
class _MathDialog extends StatefulWidget{
  const _MathDialog();
  @override State<_MathDialog> createState()=>_MathDialogState();
}
class _MathDialogState extends State<_MathDialog>{
  int grade=3,count=10,difficulty=1;
  MathOperation operation=MathOperation.multiplication;
  @override Widget build(BuildContext context)=>AlertDialog(
    title:const Text('Generatore matematico offline'),
    content:SizedBox(width:420,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      const Text('Generazione istantanea senza Ollama. Risultati calcolati in Dart.'),
      DropdownButtonFormField<int>(initialValue:grade,decoration:const InputDecoration(labelText:'Classe'),items:[for(var g=1;g<=5;g++)DropdownMenuItem(value:g,child:Text('Classe $g'))],onChanged:(v)=>setState((){grade=v!;if(grade==1)operation=MathOperation.addition;})),
      DropdownButton<MathOperation>(value:operation,isExpanded:true,items:[for(final op in MathOperation.values.where((op)=>grade>1||op==MathOperation.addition||op==MathOperation.subtraction))DropdownMenuItem(value:op,child:Text(op.label))],onChanged:(v)=>setState(()=>operation=v!)),
      DropdownButtonFormField<int>(initialValue:difficulty,decoration:const InputDecoration(labelText:'Difficoltà'),items:const [DropdownMenuItem(value:1,child:Text('Base')),DropdownMenuItem(value:2,child:Text('Intermedia')),DropdownMenuItem(value:3,child:Text('Avanzata'))],onChanged:(v)=>setState(()=>difficulty=v!)),
      Text('Esercizi: $count'),Slider(value:count.toDouble(),min:5,max:30,divisions:5,onChanged:(v)=>setState(()=>count=v.round())),
    ])),
    actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(context,MathGenerator().generate(operation:operation,grade:grade,count:count,difficulty:difficulty)),child:const Text('Genera scheda'))]);
}
