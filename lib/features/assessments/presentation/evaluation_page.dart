import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../domain/evaluation.dart';
import '../../school/data/sqlite_school_repository.dart';
import '../domain/rubric.dart';
import 'evaluation_view_model.dart';
import 'rubric_view_model.dart';

class EvaluationPage extends ConsumerStatefulWidget {
  const EvaluationPage({super.key});
  @override
  ConsumerState<EvaluationPage> createState() => _EvaluationPageState();
}

class _EvaluationPageState extends ConsumerState<EvaluationPage> {
  String classId = 'class-1';
  String? studentId;
  String subject = 'Italiano';
  String period = 'first';
  SyntheticJudgment? judgment;
  final observation = TextEditingController();
  static const subjects = ['Italiano', 'Matematica', 'Scienze', 'Storia', 'Geografia', 'Inglese', 'Educazione civica', 'Arte e immagine', 'Musica', 'Tecnologia', 'Educazione motoria'];
  String periodLabel(EvaluationPeriod value) => value == EvaluationPeriod.first ? 'Primo periodo' : 'Finale';

  @override
  void dispose() {
    observation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final school = ref.watch(schoolRepositoryProvider);
    final repo=school is SqliteSchoolRepository?school:null;
    final classes = school.classes().where((c)=>!c.archived && (repo?.activeStudents(c.id)??school.students(c.id)).isNotEmpty).toList();
    if(classes.isEmpty) return const Scaffold(body:Center(child:Text('Nessuna classe attiva con alunni.')));
    final activeClass = classes.any((c)=>c.id==classId)?classId:classes.first.id;
    final students = repo?.activeStudents(activeClass)??school.students(activeClass);
    final c=classes.firstWhere((c)=>c.id==activeClass);
    final labels=repo?.periods(c.schoolId,c.year)??{'first':'Primo periodo','finalPeriod':'Finale'};
    final activePeriod=labels.containsKey(period)?period:labels.keys.first;
    final selected = students.any((s)=>s.id==studentId)?studentId!:students.first.id;
    final rubric = ref.watch(rubricViewModelProvider);
    final evaluations = ref.watch(evaluationViewModelProvider).where((e) => e.studentId == selected);
    final evidence = ref.watch(evidenceViewModelProvider).where((e) => e.studentId == selected && e.subject == subject);
    return Scaffold(
      appBar: AppBar(title: const Text('Valutazioni dimostrative'), leading: BackButton(onPressed: () => context.go('/'))),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        const Text('Solo dati fittizi. Non inserire dati reali prima del collaudo di sicurezza.'),
        const SizedBox(height: 16),
        DropdownButton<String>(value: activeClass, isExpanded: true,
          items: [for (final c in classes) DropdownMenuItem(value: c.id, child: Text('${c.label} · ${c.year} · ${repo?.schools()[c.schoolId]??''}'))],
          onChanged: (v) => setState(() { classId = v!; studentId = null; judgment = null; observation.clear(); })),
        DropdownButton<String>(value: selected, isExpanded: true,
          items: [for (final s in students) DropdownMenuItem(value: s.id, child: Text(s.alias))],
          onChanged: (v) => setState(() { studentId = v; judgment = null; observation.clear(); })),
        DropdownButton<String>(value: subject, isExpanded: true,
          items: [for (final s in subjects) DropdownMenuItem(value: s, child: Text(s))],
          onChanged: (v) => setState(() { subject = v!; judgment = null; observation.clear(); })),
        const Divider(),
        Text('Osservazioni in itinere', style: Theme.of(context).textTheme.titleLarge),
        TextField(controller: observation, maxLines: 3, maxLength: 500,
          decoration: const InputDecoration(labelText: 'Osservazione fittizia')),
        OutlinedButton(onPressed: () {
          if (observation.text.trim().isEmpty) return;
          try {
            ref.read(evidenceViewModelProvider.notifier).add(selected, subject, observation.text.trim());
            observation.clear();
          } catch (_) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Salvataggio non riuscito')));
          }
        }, child: const Text('Aggiungi osservazione')),
        for (final item in evidence) ListTile(title: Text(item.observation)),
        const Divider(),
        Text('Giudizio per disciplina', style: Theme.of(context).textTheme.titleLarge),
        DropdownButton<String>(value: activePeriod, isExpanded: true,
          items: [for (final p in labels.entries) DropdownMenuItem(value: p.key, child: Text(p.value))],
          onChanged: (v) => setState(() { period = v!; judgment = null; })),
        DropdownButton<SyntheticJudgment>(value: judgment, isExpanded: true, hint: const Text('Seleziona il giudizio'),
          items: [for (final j in SyntheticJudgment.values) DropdownMenuItem(value: j, child: Text(j.label))],
          onChanged: (v) => setState(() => judgment = v)),
        if (judgment != null) Card(child: Padding(padding: const EdgeInsets.all(16),
          child: Text(rubric.levels.firstWhere((l) => l.judgment == judgment).description))),
        FilledButton(onPressed: judgment == null ? null : () {
          try {
            ref.read(evaluationViewModelProvider.notifier).save(studentId: selected, subject: subject, period: activePeriod=='finalPeriod'?EvaluationPeriod.finalPeriod:EvaluationPeriod.first, periodId:activePeriod, judgment: judgment!);
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Giudizio dimostrativo registrato')));
          } catch (_) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Salvataggio non riuscito')));
          }
        }, child: const Text('Registra giudizio')),
        const Divider(),
        Text('Riepilogo individuale', style: Theme.of(context).textTheme.titleLarge),
        for (final item in evaluations) ListTile(title: Text(item.subject), subtitle: Text(labels[item.periodId]??item.periodId), trailing: Text(item.judgment.label)),
      ]),
    );
  }
}
