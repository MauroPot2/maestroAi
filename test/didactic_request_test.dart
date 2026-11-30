import 'package:flutter_test/flutter_test.dart';
import 'package:maestro_ai/features/assistant/domain/didactic_request.dart';

void main() {
  test('worksheet preview includes count and review', () {
    final request = DidacticRequest(task: DidacticTask.worksheet, grade: 3,
      subject: 'Matematica', topic: 'Tabelline', difficulty: 'Base', count: 10);
    expect(request.preview, contains('Numero esercizi: 10'));
    expect(request.preview, contains('revisione del docente'));
  });
  test('invalid grade is rejected', () {
    expect(() => DidacticRequest(task: DidacticTask.lesson, grade: 6,
      subject: 'Italiano', topic: 'Testo', difficulty: 'Base', count: 10), throwsArgumentError);
  });
}
