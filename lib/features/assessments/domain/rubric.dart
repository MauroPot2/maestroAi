enum SyntheticJudgment {
  ottimo('Ottimo'),
  distinto('Distinto'),
  buono('Buono'),
  discreto('Discreto'),
  sufficiente('Sufficiente'),
  nonSufficiente('Non sufficiente');

  const SyntheticJudgment(this.label);
  final String label;
}

class RubricLevel {
  const RubricLevel({required this.judgment, required this.description});
  final SyntheticJudgment judgment;
  final String description;
}

class Rubric {
  Rubric({required this.id, required this.version, required this.source,
    required List<RubricLevel> levels})
    : levels = List.unmodifiable(levels) {
    if (version < 1 || levels.length != SyntheticJudgment.values.length ||
        levels.map((level) => level.judgment).toSet().length != levels.length ||
        levels.any((level) => level.description.trim().isEmpty)) {
      throw ArgumentError('Prospetto non valido');
    }
  }
  final String id;
  final int version;
  final String source;
  final List<RubricLevel> levels;
}
