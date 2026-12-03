import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});
  static const modules = <(String, String, String, IconData)>[
    ('/classes', 'Le mie classi', 'Consulta le classi dimostrative', Icons.groups_outlined),
    ('/evaluations', 'Valutazioni', 'Osservazioni e giudizi per disciplina', Icons.assignment_outlined),
    ('/rubrics', 'Prospetti di valutazione', 'Consulta i sei giudizi', Icons.fact_check_outlined),
    ('/assistant', 'Assistente didattico AI', 'Attività guidate e limiti del modello locale', Icons.auto_awesome_outlined),
    ('/worksheets', 'Schede e verifiche', 'Crea e consulta i documenti', Icons.description_outlined),
    ('/lessons', 'Programmazione', 'Calendario delle lezioni e registro attività', Icons.calendar_month_outlined),
    ('/archive', 'Archivio storico', 'Consulta classi e valutazioni precedenti', Icons.archive_outlined),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth >= 1050 ? 3 : constraints.maxWidth >= 560 ? 2 : 1;
      final width = (constraints.maxWidth - 48 - (columns - 1) * 12) / columns;
      return ListView(padding: const EdgeInsets.all(24), children: [
        Text('Il tuo spazio didattico', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        const Text('Scegli un’attività. Non è necessario creare una classe per preparare materiale.'),
        const SizedBox(height: 24),
        Wrap(spacing: 12, runSpacing: 12, children: [
          for (final module in modules)
            SizedBox(width: width, child: Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: ValueKey('home-${module.$1}'),
                onTap: () => context.go(module.$1),
                child: Padding(padding: const EdgeInsets.all(16), child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(module.$4, size: 28, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(height: 12),
                    Text(module.$2, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(module.$3),
                  ],
                )),
              ),
            )),
        ]),
        const SizedBox(height: 24),
        const Text('Anteprima: non inserire dati reali degli alunni.'),
      ]);
    }),
  );
}
