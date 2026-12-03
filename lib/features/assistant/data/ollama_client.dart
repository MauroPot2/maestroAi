import 'dart:async';
import 'dart:convert';
import 'dart:io';

class OllamaFailure implements Exception {
  const OllamaFailure(this.message);
  final String message;
}

abstract interface class LocalAssistantClient {
  Future<List<String>> models();
  Future<String> generate(String model, String prompt);
  void cancel();
  void dispose();
}

class OllamaClient implements LocalAssistantClient {
  static const host = '127.0.0.1';
  OllamaClient({this.port=11434});
  final int port;
  int _epoch=0;
  bool _disposed=false;
  static const allowedModels = {'qwen3:4b-instruct', 'qwen3:8b', 'gemma3:4b', 'llama3.2:3b'};
  HttpClient? _active;

  Future<Map<String,dynamic>> _json(String path, {Map<String,dynamic>? body, required Duration deadline}) async {
    if (_disposed) throw const OllamaFailure('Client chiuso.');
    if (_active != null) throw const OllamaFailure('Operazione già in corso.');
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 5);
    client.findProxy = (_) => 'DIRECT';
    _active=client;
    final timer=Timer(deadline,()=>client.close(force:true));
    try {
      final uri=Uri(scheme:'http',host:host,port:port,path:path);
      final request=await client.openUrl(body==null?'GET':'POST',uri);
      request.followRedirects=false;
      if(body!=null){
        request.headers.contentType=ContentType.json;
        request.write(jsonEncode(body));
      }
      final response=await request.close();
      if(response.statusCode!=200) throw const OllamaFailure('Ollama ha rifiutato la richiesta. Verifica modello e motore.');
      final bytes=<int>[];
      await for(final chunk in response){
        if(bytes.length+chunk.length>2*1024*1024)throw const OllamaFailure('Risposta troppo grande.');
        bytes.addAll(chunk);
      }
      return jsonDecode(utf8.decode(bytes)) as Map<String,dynamic>;
    } on OllamaFailure {rethrow;}
    catch(_){throw const OllamaFailure('Connessione locale interrotta, motore non disponibile o tempo massimo superato.');}
    finally{
      timer.cancel();
      client.close(force:true);
      if(identical(_active,client))_active=null;
    }
  }

  @override
  Future<List<String>> models() async {
    final result=await _json('/api/tags',deadline:const Duration(seconds:10));
    final entries=result['models'];
    if(entries is! List)throw const OllamaFailure('Risposta modelli non valida.');
    return entries.whereType<Map<String,dynamic>>().where((m){
      final name=m['name'];
      final details=m['details'];
      return name is String && allowedModels.contains(name) &&
        m['remote_host']==null && m['remote_model']==null &&
        m['size'] is int && (m['size'] as int)>100000000 &&
        details is Map && details['format']=='gguf';
    }).map((m)=>m['name'] as String).toSet().toList()..sort();
  }

  @override
  Future<String> generate(String model,String prompt) => generateStructured(model,prompt,null);

  Future<String> generateStructured(String model,String prompt,Map<String,dynamic>? schema,{void Function(int characters)? onProgress}) async {
    final epoch=_epoch;
    if(!allowedModels.contains(model))throw const OllamaFailure('Modello non autorizzato.');
    if(prompt.trim().isEmpty||prompt.length>5000)throw const OllamaFailure('Richiesta non valida.');
    final installed=await models();
    if(epoch!=_epoch||_disposed)throw const OllamaFailure('Operazione annullata.');
    if(!installed.contains(model))throw const OllamaFailure('Modello locale non disponibile.');
    final result=await _stream('/api/generate',deadline:const Duration(minutes:5),body:{
      'model':model,
      'prompt':prompt,
      'system':'Sei un assistente didattico per la scuola primaria italiana. Produci solo materiale didattico in italiano, adatto alla classe indicata. Non attribuire giudizi a persone, non inventare fonti. Per esercizi e verifiche separa consegne e soluzioni. Il docente deve verificare il risultato.',
      'stream':true,
      if(schema!=null)'format':schema,
      'think':false,
      'keep_alive':0,
      'options':{'temperature':0.3,'num_predict':schema==null?4096:6144,'num_ctx':8192},
    },onProgress:onProgress);
    final value=result['response'];
    if(result['done']!=true||value is! String||value.trim().isEmpty)throw const OllamaFailure('Risposta incompleta o vuota.');
    if(result['done_reason']=='length') {
      if(schema!=null)throw const OllamaFailure('Documento incompleto: nessuna bozza JSON salvata.');
      return 'ATTENZIONE: bozza incompleta, limite di generazione raggiunto. Non utilizzare senza completamento e revisione.\n\n${value.trim()}';
    }
    return value.trim();
  }

  Future<Map<String,dynamic>> _stream(String path,{required Map<String,dynamic> body,required Duration deadline,void Function(int)? onProgress,void Function(String,int?,int?)? onDownload})async{
    if(_disposed||_active!=null)throw const OllamaFailure('Motore occupato o chiuso.');
    final client=HttpClient()..connectionTimeout=const Duration(seconds:5)..findProxy=(_)=>'DIRECT';
    _active=client;
    final timer=Timer(deadline,()=>client.close(force:true));
    final buffer=StringBuffer();
    Map<String,dynamic>? last;
    var totalBytes=0;
    try{
      final request=await client.postUrl(Uri(scheme:'http',host:host,port:port,path:path));
      request.followRedirects=false;
      request.headers.contentType=ContentType.json;
      request.write(jsonEncode(body));
      final response=await request.close();
      if(response.statusCode!=200)throw const OllamaFailure('Richiesta Ollama non riuscita.');
      final limited=response.map((chunk){
        totalBytes+=chunk.length;
        if(totalBytes>8*1024*1024)throw const OllamaFailure('Risposta troppo grande.');
        return chunk;
      });
      await for(final line in limited.transform(utf8.decoder).transform(const LineSplitter())){
        if(line.trim().isEmpty)continue;
        final event=jsonDecode(line) as Map<String,dynamic>;
        if(event['error']!=null)throw const OllamaFailure('Errore restituito da Ollama.');
        final fragment=event['response'];
        if(fragment is String){buffer.write(fragment);onProgress?.call(buffer.length);}
        if(event['status'] is String)onDownload?.call(event['status'] as String,event['completed'] as int?,event['total'] as int?);
        last=event;
        if(event['done']==true||event['status']=='success')break;
      }
      if(last==null)throw const OllamaFailure('Risposta assente.');
      return {...last,'response':buffer.toString()};
    }on OllamaFailure{rethrow;}
    catch(_){throw const OllamaFailure('Connessione interrotta o tempo massimo superato.');}
    finally{timer.cancel();client.close(force:true);if(identical(_active,client))_active=null;}
  }

  Future<void> pullRecommended({void Function(String,int?,int?)? onProgress})async{
    final result=await _stream('/api/pull',deadline:const Duration(hours:2),body:{'model':'qwen3:4b-instruct','stream':true},onDownload:onProgress);
    if(result['status']!='success')throw const OllamaFailure('Download incompleto.');
  }

  @override
  void cancel(){_epoch++;_active?.close(force:true);}
  @override
  void dispose(){_disposed=true;cancel();}
}
