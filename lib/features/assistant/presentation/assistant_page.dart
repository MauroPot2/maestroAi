import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/didactic_request.dart';
import 'assistant_view_model.dart';
import '../data/ollama_client.dart';
import '../data/managed_assistant_client.dart';
import 'dart:async';
import 'dart:io';
import '../../documents/domain/didactic_document.dart';
import '../../documents/presentation/document_editor.dart';
import 'dart:convert';

class AssistantPage extends ConsumerStatefulWidget {
  const AssistantPage({super.key});
  @override
  ConsumerState<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends ConsumerState<AssistantPage> {
  DidacticTask task = DidacticTask.worksheet;
  int grade = 3;
  String subject = 'Matematica';
  String difficulty = 'Intermedia';
  int count = 10;
  final topic = TextEditingController();
  String? preview;
  bool downloading=false;
  String progress='';
  double? fraction;
  int generationToken=0;
  Timer? elapsedTimer;
  int elapsed=0;
  @override void initState(){super.initState();WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)unawaited(_prepareEngine());});}
  Future<void> _prepareEngine()async{
    await ref.read(assistantViewModelProvider.notifier).refresh();
    if(!mounted||!Platform.isWindows)return;
    final state=ref.read(assistantViewModelProvider);
    if(state.error==null&&state.models.isEmpty&&ref.read(localAssistantClientProvider) is ManagedAssistantClient)await downloadModel();
  }
  Future<void> downloadModel()async{
    final client=ref.read(localAssistantClientProvider);
    if(client is! ManagedAssistantClient)return;
    final confirmed=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(title:const Text('Scaricare il modello locale?'),content:const Text('Il download richiede Internet e circa 2,5 GB di spazio. Dopo il download la generazione è locale. Nessun contenuto didattico viene inviato durante il download.'),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Scarica'))]));
    if(!mounted||confirmed!=true)return;
    setState((){downloading=true;progress='Avvio download';fraction=null;});
    try{
      await client.pullRecommended(onProgress:(status,done,total){if(mounted)setState((){progress=status;fraction=done!=null&&total!=null&&total>0?(done/total).clamp(0.0,1.0).toDouble():null;});});
      if(mounted)await ref.read(assistantViewModelProvider.notifier).refresh();
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e is OllamaFailure?e.message:'Download non riuscito.')));}
    finally{if(mounted)setState(()=>downloading=false);}
  }
  bool documentBusy=false;
  Future<void> generateDocument(String model)async{
    final input=request();
    final client=ref.read(localAssistantClientProvider);
    if(client is! ManagedAssistantClient)return;
    final token=++generationToken;
    setState((){documentBusy=true;progress='Preparazione del modello';elapsed=0;});
    elapsedTimer?.cancel();
    elapsedTimer=Timer.periodic(const Duration(seconds:1),(_){if(mounted)setState(()=>elapsed++);});
    try{
      final raw=await client.generateStructured(model,input.preview+'\nRestituisci solo JSON. Ogni blocco contiene kind, text, answer, options, points. Per risposta multipla answer coincide con una opzione. Per vero/falso answer è Vero o Falso. Per altri blocchi options è []. Separa soluzioni da consegne. Rispetta esattamente il numero di esercizi.',DidacticDocument.schema,onProgress:(characters){if(mounted&&token==generationToken)setState(()=>progress='Generazione: $characters caratteri ricevuti');});
      if(!mounted||token!=generationToken)return;
      final doc=DidacticDocument.decode(raw,subject:input.subject,grade:input.grade,expectedCount:input.requiresCount?input.count:null);
      if(!mounted)return;
      elapsedTimer?.cancel();
      await Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>DocumentEditor(initial:doc,regenerate:(block)async{
        final raw=await client.generateStructured(model,'Crea un singolo blocco sostitutivo, stessa tipologia e difficoltà. '+input.preview+'\nBlocco: '+jsonEncode(block.toJson()),DidacticDocument.blockSchema);
        final replacement=DidacticBlock.fromJson(jsonDecode(raw) as Map<String,dynamic>);
        if(replacement.kind!=block.kind)throw const FormatException('Tipologia diversa');
        return replacement;
      })));
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e is OllamaFailure?e.message:'Documento non valido. Riprova con una richiesta più breve.')));}
    finally{elapsedTimer?.cancel();if(mounted)setState(()=>documentBusy=false);}
  }
  DidacticRequest request()=>DidacticRequest(task:task,grade:grade,subject:subject,topic:topic.text,difficulty:difficulty,count:count);
  static const subjects = ['Italiano', 'Matematica', 'Storia', 'Geografia', 'Scienze', 'Inglese', 'Educazione civica', 'Arte', 'Musica', 'Tecnologia'];

  @override
  void dispose() {
    elapsedTimer?.cancel();
    generationToken++;
    topic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(localAssistantClientProvider);
    final ai=ref.watch(assistantViewModelProvider);
    final vm=ref.read(assistantViewModelProvider.notifier);
    return Scaffold(
    appBar: AppBar(title: const Text('Assistente didattico AI'), automaticallyImplyLeading: false),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      Card(child: ListTile(
        leading: const Icon(Icons.info_outline),
        title: Text(ai.busy?'Preparazione motore locale…':ai.error!=null?'Motore locale non collegato':ai.models.isNotEmpty?'Modelli locali rilevati':ai.checked?'Motore collegato, modello mancante':'Motore locale non collegato'),
        subtitle: const Text('Motore dedicato su loopback, avviato dall’app con funzioni cloud disabilitate. Non inserire dati personali.'),
      )),
      OutlinedButton(onPressed:(ai.busy||documentBusy||downloading)?null:vm.refresh,child:const Text('Rileva modelli locali')),
      if(ai.models.isNotEmpty) DropdownButton<String>(value:ai.selected,isExpanded:true,
        items:[for(final m in ai.models)DropdownMenuItem(value:m,child:Text(m))],onChanged:(ai.busy||documentBusy||downloading)?null:vm.select),
      if(ai.error!=null)SelectableText(ai.error!),
      if(ai.checked&&ai.error==null&&ai.models.isEmpty&&!ai.busy)const Text('Motore raggiungibile. Scarica il modello per attivare l’assistente.'),
      if(ai.checked&&ai.error==null&&!ai.models.contains('qwen3:4b-instruct'))OutlinedButton(onPressed:ai.busy||documentBusy||downloading?null:downloadModel,child:const Text('Scarica modello consigliato')),
      if(downloading)...[LinearProgressIndicator(value:fraction),Text(progress),OutlinedButton(onPressed:()=>ref.read(localAssistantClientProvider).cancel(),child:const Text('Annulla download'))],
      const SizedBox(height: 12),
      Text('Cosa può fare il modulo previsto', style: Theme.of(context).textTheme.titleLarge),
      const Text('Schede, verifiche, lezioni, testi semplificati, giochi e rielaborazione di testi selezionati.'),
      const SizedBox(height: 8),
      Text('Limiti e sicurezza', style: Theme.of(context).textTheme.titleLarge),
      const Text('Nessuna ricerca online, notizie in tempo reale o verifica delle norme vigenti. Nessun accesso al registro degli alunni, ai file non selezionati o ai comandi del computer. Nessuna attribuzione automatica di giudizi. Revisione del docente obbligatoria. Non inserire dati personali.'),
      const Divider(height: 32),
      AbsorbPointer(absorbing:ai.busy||documentBusy||downloading,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      DropdownButton<DidacticTask>(value: task, isExpanded: true,
        items: [for (final t in DidacticTask.values) DropdownMenuItem(value: t, child: Text(t.label))],
        onChanged: (v) => setState(() { task = v!; preview = null; })),
      DropdownButton<int>(value: grade, isExpanded: true,
        items: [for (var g = 1; g <= 5; g++) DropdownMenuItem(value: g, child: Text('Classe $gª'))],
        onChanged: (v) => setState(() { grade = v!; preview = null; })),
      DropdownButton<String>(value: subject, isExpanded: true,
        items: [for (final s in subjects) DropdownMenuItem(value: s, child: Text(s))],
        onChanged: (v) => setState(() { subject = v!; preview = null; })),
      DropdownButton<String>(value: difficulty, isExpanded: true,
        items: [for (final d in ['Base', 'Intermedia', 'Avanzata']) DropdownMenuItem(value: d, child: Text(d))],
        onChanged: (v) => setState(() { difficulty = v!; preview = null; })),
      if (task == DidacticTask.worksheet || task == DidacticTask.exam) ...[
        Text('Numero di esercizi: $count'),
        Slider(min: 5, max: 30, divisions: 5, value: count.toDouble(),
          onChanged: (v) => setState(() { count = v.round(); preview = null; })),
      ],
      TextField(controller: topic, maxLines: 4, maxLength: 2000,
        decoration: const InputDecoration(labelText: 'Argomento o testo senza dati personali'),
        onChanged: (_) => setState(() => preview = null)),
      ])),
      FilledButton(onPressed: ai.busy||documentBusy||downloading||topic.text.trim().isEmpty ? null : () {
        final request = DidacticRequest(task: task, grade: grade, subject: subject,
          topic: topic.text, difficulty: difficulty, count: count);
        setState(() => preview = request.preview);
      }, child: const Text('Anteprima richiesta')),
      FilledButton(onPressed:ai.busy||documentBusy||downloading||ai.selected==null||topic.text.trim().isEmpty?null:()=>generateDocument(ai.selected!),child:const Text('Genera documento')),
      if(documentBusy)...[const LinearProgressIndicator(),Text('$progress · $elapsed s'),OutlinedButton(onPressed:(){generationToken++;ref.read(localAssistantClientProvider).cancel();},child:const Text('Annulla generazione'))],
      if(ai.busy)...[
        const LinearProgressIndicator(),
        OutlinedButton(onPressed:vm.cancel,child:const Text('Annulla operazione')),
      ],

      if(ai.output!=null)...[
        const Divider(),
        Text('Bozza da revisionare · ${ai.elapsed?.inSeconds??0} s'),
        SelectableText(ai.output!),
      ],
      if (preview != null) ...[
        const SizedBox(height: 16),
        const Text('Anteprima della richiesta'),
        SelectableText(preview!),
      ],
    ]),
  );
  }
}
