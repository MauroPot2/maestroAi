import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Maestro AI')),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      Text('Il tuo spazio didattico', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 8),
      const Text('Scuola primaria · Anteprima locale'),
      const SizedBox(height: 24),
      Card(child: ListTile(
        leading: const Icon(Icons.fact_check_outlined),
        title: const Text('Prospetti di valutazione'),
        subtitle: const Text('Consulta i sei giudizi di riferimento'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.go('/rubrics'),
      )),
      Card(child: ListTile(leading: const Icon(Icons.assignment_outlined), title: const Text('Valutazioni'), subtitle: const Text('Registro dimostrativo'), onTap: () => context.go('/evaluations'))),
      for (final title in ['Classi e alunni', 'Schede e verifiche', 'Archivio', 'Ollama'])
        Card(child: ListTile(title: Text(title), subtitle: const Text('In sviluppo'), enabled: false)),
      const SizedBox(height: 16),
      const Text('Anteprima: non inserire dati reali degli alunni.'),
    ]),
  );
}
