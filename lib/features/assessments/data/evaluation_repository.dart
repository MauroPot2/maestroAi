import '../domain/evaluation.dart';

abstract interface class EvaluationRepository {
  List<PeriodicEvaluation> all();
  void save(PeriodicEvaluation evaluation);
  List<LearningEvidence> evidence();
  void addEvidence(LearningEvidence item);
}

class MemoryEvaluationRepository implements EvaluationRepository {
  final List<PeriodicEvaluation> _items = [];
  final List<LearningEvidence> _evidence = [];

  @override
  List<PeriodicEvaluation> all() => List.unmodifiable(_items);

  @override
  void save(PeriodicEvaluation evaluation) {
    _items.removeWhere((item) => item.studentId == evaluation.studentId &&
        item.subject == evaluation.subject && item.periodId == evaluation.periodId);
    _items.add(evaluation);
  }

  @override
  List<LearningEvidence> evidence() => List.unmodifiable(_evidence);

  @override
  void addEvidence(LearningEvidence item) => _evidence.add(item);
}
