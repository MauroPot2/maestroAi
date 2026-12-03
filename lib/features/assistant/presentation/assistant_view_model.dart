import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/ollama_client.dart';
import '../data/managed_assistant_client.dart';
import '../domain/didactic_request.dart';

final localAssistantClientProvider=Provider.autoDispose<LocalAssistantClient>((ref){
  final client=ManagedAssistantClient();
  ref.onDispose(client.dispose);
  return client;
});

class AssistantState {
  const AssistantState({this.models=const [],this.selected,this.busy=false,this.checked=false,this.error,this.output,this.elapsed});
  final List<String> models;
  final String? selected;
  final bool busy;
  final bool checked;
  final String? error;
  final String? output;
  final Duration? elapsed;
}

final assistantViewModelProvider=NotifierProvider.autoDispose<AssistantViewModel,AssistantState>(AssistantViewModel.new);

class AssistantViewModel extends Notifier<AssistantState>{
  int _operation=0;
  @override
  AssistantState build(){
    ref.watch(localAssistantClientProvider);
    ref.onDispose(()=>_operation++);
    return const AssistantState();
  }
  Future<void> refresh() async {
    if(state.busy)return;
    final token=++_operation;
    state=const AssistantState(busy:true);
    try{
      final models=await ref.read(localAssistantClientProvider).models();
      if(token!=_operation)return;
      state=AssistantState(models:models,selected:models.isEmpty?null:models.contains('qwen3:4b-instruct')?'qwen3:4b-instruct':models.first,checked:true);
    }catch(e){
      if(token!=_operation)return;
      state=AssistantState(checked:true,error:e is OllamaFailure?e.message:'Motore locale non disponibile.');
    }
  }
  void select(String? model){
    if(state.busy||!state.models.contains(model))return;
    state=AssistantState(models:state.models,selected:model,checked:true);
  }
  Future<void> generate(DidacticRequest request)async{
    final model=state.selected;
    if(state.busy||model==null)return;
    final token=++_operation;
    final models=state.models;
    state=AssistantState(models:models,selected:model,busy:true,checked:true);
    final watch=Stopwatch()..start();
    try{
      final output=await ref.read(localAssistantClientProvider).generate(model,request.preview);
      if(token!=_operation)return;
      state=AssistantState(models:models,selected:model,checked:true,output:output,elapsed:watch.elapsed);
    }catch(e){
      if(token!=_operation)return;
      state=AssistantState(models:models,selected:model,checked:true,error:e is OllamaFailure?e.message:'Generazione non riuscita.');
    }
  }
  void cancel(){
    if(!state.busy)return;
    _operation++;
    ref.read(localAssistantClientProvider).cancel();
    state=AssistantState(models:state.models,selected:state.selected,checked:state.checked,error:'Operazione annullata.');
  }
}
