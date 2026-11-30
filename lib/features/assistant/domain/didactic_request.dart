enum DidacticTask {
  worksheet('Scheda didattica'),
  exam('Verifica'),
  lesson('Lezione'),
  simplify('Testo semplificato'),
  game('Gioco didattico'),
  rewrite('Rielaborazione testo');

  const DidacticTask(this.label);
  final String label;
}

class DidacticRequest {
  DidacticRequest({required this.task, required this.grade, required String subject,
    required String topic, required this.difficulty, required this.count})
    : subject = subject.trim(), topic = topic.trim() {
    if (grade < 1 || grade > 5 || this.subject.isEmpty ||
        this.topic.isEmpty || this.topic.length > 2000 ||
        !['Base', 'Intermedia', 'Avanzata'].contains(difficulty) ||
        count < 5 || count > 30) {
      throw ArgumentError('Richiesta didattica non valida');
    }
  }
  final DidacticTask task;
  final int grade;
  final String subject;
  final String topic;
  final String difficulty;
  final int count;

  bool get requiresCount => task == DidacticTask.worksheet || task == DidacticTask.exam;

  String get preview => [
    'Attività: ${task.label}',
    'Classe di riferimento: $gradeª primaria',
    'Materia: $subject',
    'Difficoltà: $difficulty',
    if (requiresCount) 'Numero esercizi: $count',
    'Argomento o testo: $topic',
    'Usa un linguaggio adeguato alla classe. Non inventare fonti.',
    'Il risultato richiede revisione del docente.',
  ].join('\n');
}
