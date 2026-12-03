import 'package:flutter_test/flutter_test.dart';
import 'package:maestro_ai/features/assessments/domain/evaluation.dart';
import 'package:maestro_ai/features/assessments/domain/rubric.dart';
import 'package:maestro_ai/features/assessments/data/evaluation_repository.dart';

void main() {
  PeriodicEvaluation item(SyntheticJudgment judgment, EvaluationPeriod period) => PeriodicEvaluation(
    studentId: 'demo', subject: 'Italiano', period: period, judgment: judgment,
    rubricId: 'demo', rubricVersion: 1, descriptor: 'Descrittore dimostrativo',
  );
  test('one judgment per student, subject and period', () {
    final repo = MemoryEvaluationRepository();
    repo.save(item(SyntheticJudgment.buono, EvaluationPeriod.first));
    repo.save(item(SyntheticJudgment.ottimo, EvaluationPeriod.first));
    repo.save(item(SyntheticJudgment.distinto, EvaluationPeriod.finalPeriod));
    expect(repo.all(), hasLength(2));
    expect(repo.all().first.judgment, SyntheticJudgment.ottimo);
  });
  test('evidence does not generate a periodic judgment', () {
    final repo = MemoryEvaluationRepository();
    repo.addEvidence(LearningEvidence(studentId: 'demo', subject: 'Italiano', observation: 'Demo', recordedAt: DateTime(2026)));
    expect(repo.evidence(), hasLength(1));
    expect(repo.all(), isEmpty);
  });
}
