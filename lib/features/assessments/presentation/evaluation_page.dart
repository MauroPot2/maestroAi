import 'package:flutter/material.dart';
import '../../../app/workspace_components.dart';
import '../../timetable/data/timetable_repository.dart';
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
    final timetable=repo==null?null:TimetableRepository(repo.database);
    final assigned=timetable?.assignments().where((a)=>a.classId==activeClass).map((a)=>a.subjectId).toSet()??<String>{};
    final subjectOptions=<String>{...subjects,...?timetable?.subjects().where((s)=>assigned.contains(s.id)).map((s)=>s.name),subject}.toList();
    final evidence = ref.watch(evidenceViewModelProvider).where((e) => e.studentId == selected && e.subject == subject);
    return Scaffold(
      appBar: AppBar(title: const Text('Valutazioni dimostrative'), leading: BackButton(onPressed: () => context.go('/'))),
      body: WorkspaceContent(children: [
        const Text('Solo dati fittizi. Non inserire dati reali prima del collaudo di sicurezza.'),
        const SizedBox(height: 16),
        WorkspaceSection(title:'Alunno e disciplina',icon:Icons.person_outline,children:[WorkspaceFields(children:[
        DropdownButtonFormField<String>(key:ValueKey(activeClass),initialValue: activeClass, isExpanded: true,decoration:const InputDecoration(labelText:'Classe'),
          items: [for (final c in classes) DropdownMenuItem(value: c.id, child: Text('${c.label} · ${c.year} · ${repo?.schools()[c.schoolId]??''}',overflow:TextOverflow.ellipsis))],
          onChanged: (v) => setState(() { classId = v!; studentId = null; judgment = null; observation.clear(); })),
        DropdownButtonFormField<String>(key:ValueKey(selected),initialValue: selected, isExpanded: true,decoration:const InputDecoration(labelText:'Alunno'),
          items: [for (final s in students) DropdownMenuItem(value: s.id, child: Text(s.alias,overflow:TextOverflow.ellipsis))],
          onChanged: (v) => setState(() { studentId = v; judgment = null; observation.clear(); })),
        DropdownButtonFormField<String>(key:ValueKey(subject),initialValue: subject, isExpanded: true,decoration:const InputDecoration(labelText:'Disciplina'),
          items: [for (final s in subjectOptions) DropdownMenuItem(value: s, child: Text(s))],
          onChanged: (v) => setState(() { subject = v!; judgment = null; observation.clear(); })),
        ])]),
        WorkspaceSection(title:'Osservazioni in itinere',icon:Icons.notes_outlined,subtitle:'Registra evidenze durante il percorso didattico.',children:[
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
        if(evidence.isEmpty)const Text('Nessuna osservazione per questa disciplina.'),
        for (final item in evidence) ListTile(leading:const Icon(Icons.notes),title: Text(item.observation)),
        ]),
        WorkspaceSection(title:'Giudizio per disciplina',icon:Icons.fact_check_outlined,children:[
        DropdownButtonFormField<String>(key:ValueKey(activePeriod),initialValue: activePeriod, isExpanded: true,decoration:const InputDecoration(labelText:'Periodo'),
          items: [for (final p in labels.entries) DropdownMenuItem(value: p.key, child: Text(p.value))],
          onChanged: (v) => setState(() { period = v!; judgment = null; })),
        Wrap(spacing:8,runSpacing:8,children:[for(final j in SyntheticJudgment.values)ChoiceChip(label:Text(j.label),selected:judgment==j,onSelected:(_)=>setState(()=>judgment=j))]),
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
        ]),
        WorkspaceSection(title:'Riepilogo individuale',icon:Icons.history,children:[
        if(evaluations.isEmpty)const Text('Nessun giudizio ancora registrato.'),
        for (final item in evaluations) ListTile(title: Text(item.subject), subtitle: Text(labels[item.periodId]??item.periodId), trailing: Text(item.judgment.label)),
        ]),
      ]),
    );
  }
}
