import 'package:flutter/material.dart';
import '../domain/didactic_request.dart';

class AssistantPage extends StatefulWidget {
  const AssistantPage({super.key});
  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  DidacticTask task = DidacticTask.worksheet;
  int grade = 3;
  String subject = 'Matematica';
  String difficulty = 'Intermedia';
  int count = 10;
  final topic = TextEditingController();
  String? preview;
  static const subjects = ['Italiano', 'Matematica', 'Storia', 'Geografia', 'Scienze', 'Inglese', 'Educazione civica', 'Arte', 'Musica', 'Tecnologia'];

  @override
  void dispose() {
    topic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Assistente didattico AI'), automaticallyImplyLeading: false),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      const Card(child: ListTile(
        leading: Icon(Icons.info_outline),
        title: Text('Motore locale non collegato'),
        subtitle: Text('Questa anteprima prepara una richiesta. Non genera ancora materiale e non invia dati a Ollama.'),
      )),
      const SizedBox(height: 12),
      Text('Cosa può fare il modulo previsto', style: Theme.of(context).textTheme.titleLarge),
      const Text('Schede, verifiche, lezioni, testi semplificati, giochi e rielaborazione di testi selezionati.'),
      const SizedBox(height: 8),
      Text('Limiti e sicurezza', style: Theme.of(context).textTheme.titleLarge),
      const Text('Nessuna ricerca online, notizie in tempo reale o verifica delle norme vigenti. Nessun accesso al registro degli alunni, ai file non selezionati o ai comandi del computer. Nessuna attribuzione automatica di giudizi. Revisione del docente obbligatoria. Non inserire dati personali.'),
      const Divider(height: 32),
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
      FilledButton(onPressed: topic.text.trim().isEmpty ? null : () {
        final request = DidacticRequest(task: task, grade: grade, subject: subject,
          topic: topic.text, difficulty: difficulty, count: count);
        setState(() => preview = request.preview);
      }, child: const Text('Anteprima richiesta')),
      if (preview != null) ...[
        const SizedBox(height: 16),
        const Text('Richiesta preparata · non inviata'),
        SelectableText(preview!),
      ],
    ]),
  );
}
