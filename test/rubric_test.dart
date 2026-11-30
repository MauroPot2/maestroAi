import 'package:flutter_test/flutter_test.dart';
import 'package:maestro_ai/features/assessments/data/rubric_repository.dart';
import 'package:maestro_ai/features/assessments/domain/rubric.dart';

void main() {
  test('demo contains six distinct judgments', () {
    final rubric = DemoRubricRepository().referenceRubric();
    expect(rubric.levels.map((level) => level.judgment), SyntheticJudgment.values);
    expect(rubric.version, 1);
  });
  test('incomplete rubric is rejected', () {
    expect(() => Rubric(id: 'test', version: 1, source: 'test', levels: []), throwsArgumentError);
  });
}
