import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../assessments/presentation/evaluation_view_model.dart';

class ClassesPage extends ConsumerWidget {
  const ClassesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final school = ref.watch(schoolRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Le mie classi'), automaticallyImplyLeading: false),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        const Text('Anno scolastico dimostrativo. Creazione classi e passaggio di anno in sviluppo.'),
        const SizedBox(height: 16),
        for (final c in school.classes())
          Card(child: ExpansionTile(
            title: Text(c.label),
            subtitle: Text('${c.year} · ${school.students(c.id).length} alunni dimostrativi'),
            children: [
              for (final student in school.students(c.id)) ListTile(title: Text(student.alias)),
            ],
          )),
      ]),
    );
  }
}
