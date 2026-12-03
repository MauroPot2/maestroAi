import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maestro_ai/app/maestro_app.dart';
import 'package:maestro_ai/features/assistant/data/ollama_client.dart';
import 'package:maestro_ai/features/assistant/presentation/assistant_view_model.dart';

class EmptyClient implements LocalAssistantClient {
  @override Future<List<String>> models()async=>[];
  @override Future<String> generate(String model,String prompt)async=>'';
  @override void cancel(){}
  @override void dispose(){}
}

void main() {
  testWidgets('dashboard opens the demonstration rubric', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MaestroApp()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const ValueKey('home-/rubrics')), 200, scrollable:find.descendant(of:find.byKey(const ValueKey('dashboard-scroll')),matching:find.byType(Scrollable)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-/rubrics')));
    await tester.pumpAndSettle();
    expect(find.text('Prospetto di valutazione'), findsOneWidget);
    expect(find.text('Ottimo'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
  });
  testWidgets('assistant works without a class and discloses no engine', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides:[localAssistantClientProvider.overrideWithValue(EmptyClient())],child:const MaestroApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-/assistant')));
    await tester.pumpAndSettle();
    expect(find.text('Motore collegato, modello mancante'), findsOneWidget);
    expect(find.text('Assistente didattico AI'), findsOneWidget);
  });
}
