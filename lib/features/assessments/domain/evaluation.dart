import 'rubric.dart';

enum EvaluationPeriod { first, finalPeriod }

class PeriodicEvaluation {
  PeriodicEvaluation({
    required this.studentId,
    required this.subject,
    required this.period,
    String? periodId,
    required this.judgment,
    required this.rubricId,
    required this.rubricVersion,
    required this.descriptor,
  }):periodId=periodId??period.name {
    if ([studentId, subject, rubricId, descriptor].any((v) => v.trim().isEmpty) || rubricVersion < 1) {
      throw ArgumentError('Valutazione non valida');
    }
  }
  final String studentId;
  final String subject;
  final EvaluationPeriod period;
  final String periodId;
  final SyntheticJudgment judgment;
  final String rubricId;
  final int rubricVersion;
  final String descriptor;
}

class LearningEvidence {
  LearningEvidence({required this.studentId, required this.subject,
    required this.observation, required this.recordedAt}) {
    if ([studentId, subject, observation].any((v) => v.trim().isEmpty)) {
      throw ArgumentError('Evidenza non valida');
    }
  }
  final String studentId;
  final String subject;
  final String observation;
  final DateTime recordedAt;
}
