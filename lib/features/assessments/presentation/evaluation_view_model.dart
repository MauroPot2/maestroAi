import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../school/data/school_repository.dart';
import '../data/evaluation_repository.dart';
import '../domain/evaluation.dart';
import '../domain/rubric.dart';
import 'rubric_view_model.dart';

final schoolRepositoryProvider = Provider<SchoolRepository>((ref) => DemoSchoolRepository());
final evaluationRepositoryProvider = Provider<EvaluationRepository>((ref) => MemoryEvaluationRepository());

final evaluationViewModelProvider = NotifierProvider<EvaluationViewModel, List<PeriodicEvaluation>>(EvaluationViewModel.new);
class EvaluationViewModel extends Notifier<List<PeriodicEvaluation>> {
  @override
  List<PeriodicEvaluation> build() => ref.watch(evaluationRepositoryProvider).all();

  void save({required String studentId, required String subject,
    required EvaluationPeriod period, String? periodId, required SyntheticJudgment judgment}) {
    final rubric = ref.read(rubricViewModelProvider);
    final level = rubric.levels.firstWhere((item) => item.judgment == judgment);
    final repository = ref.read(evaluationRepositoryProvider);
    repository.save(PeriodicEvaluation(studentId: studentId, subject: subject,
      period: period, periodId:periodId, judgment: judgment, rubricId: rubric.id,
      rubricVersion: rubric.version, descriptor: level.description));
    state = repository.all();
  }
}

final evidenceViewModelProvider = NotifierProvider<EvidenceViewModel, List<LearningEvidence>>(EvidenceViewModel.new);
class EvidenceViewModel extends Notifier<List<LearningEvidence>> {
  @override
  List<LearningEvidence> build() => ref.watch(evaluationRepositoryProvider).evidence();

  void add(String studentId, String subject, String observation) {
    final repository = ref.read(evaluationRepositoryProvider);
    repository.addEvidence(LearningEvidence(studentId: studentId, subject: subject,
      observation: observation, recordedAt: DateTime.now()));
    state = repository.evidence();
  }
}
