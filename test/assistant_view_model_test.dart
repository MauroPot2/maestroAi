import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maestro_ai/features/assistant/data/ollama_client.dart';
import 'package:maestro_ai/features/assistant/domain/didactic_request.dart';
import 'package:maestro_ai/features/assistant/presentation/assistant_view_model.dart';

class FakeClient implements LocalAssistantClient {
  @override Future<List<String>> models()async=>['qwen3:4b'];
  @override Future<String> generate(String model,String prompt)async=>'Bozza didattica';
  @override void cancel(){}
  @override void dispose(){}
}
void main(){
  test('detects model and generates a draft without school data',()async{
    final container=ProviderContainer(overrides:[localAssistantClientProvider.overrideWithValue(FakeClient())]);
    addTearDown(container.dispose);
    final sub=container.listen(assistantViewModelProvider,(_,_){});addTearDown(sub.close);
    final vm=container.read(assistantViewModelProvider.notifier);
    await vm.refresh();
    expect(container.read(assistantViewModelProvider).selected,'qwen3:4b');
    await vm.generate(DidacticRequest(task:DidacticTask.lesson,grade:3,subject:'Italiano',topic:'Verbi',difficulty:'Base',count:10));
    expect(container.read(assistantViewModelProvider).output,'Bozza didattica');
  });
  test('rejects cloud model before making a request',()async{
    final client=OllamaClient();addTearDown(client.dispose);
    await expectLater(client.generate('some-model:cloud','test'),throwsA(isA<OllamaFailure>()));
  });
}
