import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maestro_ai/app/maestro_app.dart';

void main() {
  testWidgets('dashboard opens the demonstration rubric', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MaestroApp()));
    await tester.pumpAndSettle();
    expect(find.text('Maestro AI'), findsOneWidget);
    await tester.tap(find.text('Prospetti di valutazione'));
    await tester.pumpAndSettle();
    expect(find.text('Prospetto dimostrativo'), findsOneWidget);
    expect(find.text('Ottimo'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
  });
}
