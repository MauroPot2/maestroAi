import '../domain/rubric.dart';

abstract interface class RubricRepository {
  Rubric referenceRubric();
}

class DemoRubricRepository implements RubricRepository {
  @override
  Rubric referenceRubric() => Rubric(
    id: 'demo-reference',
    version: 1,
    source: 'Sintesi dimostrativa del prospetto condiviso; da confermare dal docente.',
    levels: const [
      RubricLevel(judgment: SyntheticJudgment.ottimo, description: 'Completa autonomia, situazioni nuove e complesse, originalità e capacità critica.'),
      RubricLevel(judgment: SyntheticJudgment.distinto, description: 'Autonomia, problemi difficili e linguaggio corretto con argomentazione.'),
      RubricLevel(judgment: SyntheticJudgment.buono, description: 'Autonomia, risoluzione di problemi e collegamenti tra informazioni.'),
      RubricLevel(judgment: SyntheticJudgment.discreto, description: 'Parziale autonomia, problemi non complessi e lessico semplice.'),
      RubricLevel(judgment: SyntheticJudgment.sufficiente, description: 'Guida del docente, compiti semplici già affrontati e lessico limitato.'),
      RubricLevel(judgment: SyntheticJudgment.nonSufficiente, description: 'Difficoltà nello svolgimento anche con guida, applicazione saltuaria delle conoscenze.'),
    ],
  );
}
