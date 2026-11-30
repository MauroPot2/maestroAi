import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/didactic_request.dart';
import 'assistant_view_model.dart';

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
  bool localOnlyConfirmed=false;
  DidacticRequest request()=>DidacticRequest(task:task,grade:grade,subject:subject,topic:topic.text,difficulty:difficulty,count:count);
  static const subjects = ['Italiano', 'Matematica', 'Storia', 'Geografia', 'Scienze', 'Inglese', 'Educazione civica', 'Arte', 'Musica', 'Tecnologia'];

  @override
  void dispose() {
    topic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ai=ref.watch(assistantViewModelProvider);
    final vm=ref.read(assistantViewModelProvider.notifier);
    return Scaffold(
    appBar: AppBar(title: const Text('Assistente didattico AI'), automaticallyImplyLeading: false),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      Card(child: ListTile(
        leading: const Icon(Icons.info_outline),
        title: Text(ai.models.isEmpty?'Motore locale non collegato':'Modelli locali rilevati'),
        subtitle: const Text('Ollama · 127.0.0.1:11434. Installa e avvia Ollama separatamente.'),
      )),
      OutlinedButton(onPressed:ai.busy?null:vm.refresh,child:const Text('Rileva modelli locali')),
      if(ai.models.isNotEmpty) DropdownButton<String>(value:ai.selected,isExpanded:true,
        items:[for(final m in ai.models)DropdownMenuItem(value:m,child:Text(m))],onChanged:ai.busy?null:vm.select),
      if(ai.checked&&ai.models.isEmpty&&!ai.busy)const Text('Nessun modello compatibile trovato. Prova ollama pull qwen3:4b.'),
      CheckboxListTile(value:localOnlyConfirmed,onChanged:ai.busy?null:(v)=>setState(()=>localOnlyConfirmed=v??false),
        title:const Text('Ho disabilitato le funzioni cloud di Ollama'),
        subtitle:const Text('OLLAMA_NO_CLOUD=1, riavvia Ollama. Non inserire dati personali. La configurazione del server non è verificabile da questa app.')),
      const SizedBox(height: 12),
      Text('Cosa può fare il modulo previsto', style: Theme.of(context).textTheme.titleLarge),
      const Text('Schede, verifiche, lezioni, testi semplificati, giochi e rielaborazione di testi selezionati.'),
      const SizedBox(height: 8),
      Text('Limiti e sicurezza', style: Theme.of(context).textTheme.titleLarge),
      const Text('Nessuna ricerca online, notizie in tempo reale o verifica delle norme vigenti. Nessun accesso al registro degli alunni, ai file non selezionati o ai comandi del computer. Nessuna attribuzione automatica di giudizi. Revisione del docente obbligatoria. Non inserire dati personali.'),
      const Divider(height: 32),
      AbsorbPointer(absorbing:ai.busy,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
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
      FilledButton(onPressed: ai.busy||topic.text.trim().isEmpty ? null : () {
        final request = DidacticRequest(task: task, grade: grade, subject: subject,
          topic: topic.text, difficulty: difficulty, count: count);
        setState(() => preview = request.preview);
      }, child: const Text('Anteprima richiesta')),
      FilledButton(onPressed:ai.busy||!localOnlyConfirmed||ai.selected==null||topic.text.trim().isEmpty?null:()=>vm.generate(request()),child:const Text('Genera in locale')),
      if(ai.busy)...[
        const LinearProgressIndicator(),
        OutlinedButton(onPressed:vm.cancel,child:const Text('Annulla operazione')),
      ],
      if(ai.error!=null) Text(ai.error!),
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
