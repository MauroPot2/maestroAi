import 'dart:io';
import 'managed_ollama.dart';
import 'ollama_client.dart';

class ManagedAssistantClient implements LocalAssistantClient {
  static const macServicePort=11435;
  final ManagedOllama engine=ManagedOllama();
  OllamaClient? _client;
  bool _disposed=false;
  int _epoch=0;
  Future<OllamaClient> _ready()async{
    final token=_epoch;
    final port=Platform.isMacOS?macServicePort:await engine.start();
    if(_disposed||token!=_epoch)throw const OllamaFailure('Operazione annullata.');
    if(_client?.port!=port){_client?.dispose();_client=OllamaClient(port:port);}
    return _client!;
  }
  @override Future<List<String>> models()async{
    try{return await (await _ready()).models();}
    on OllamaFailure{
      if(Platform.isMacOS)throw const OllamaFailure('Servizio Ollama non raggiungibile sulla porta 11435. Esegui lo script di configurazione macOS e riprova.');
      rethrow;
    }
  }
  @override Future<String> generate(String model,String prompt)async=>(await _ready()).generate(model,prompt);
  Future<String> generateStructured(String model,String prompt,Map<String,dynamic> schema,{void Function(int)? onProgress})async=>(await _ready()).generateStructured(model,prompt,schema,onProgress:onProgress);
  Future<void> pullRecommended({void Function(String,int?,int?)? onProgress})async=>(await _ready()).pullRecommended(onProgress:onProgress);
  @override void cancel(){_epoch++;_client?.cancel();}
  @override void dispose(){_disposed=true;cancel();_client?.dispose();engine.dispose();}
}
