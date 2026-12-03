import 'dart:async';
import 'dart:io';
import 'ollama_client.dart';

/// Owns only the child process started here. Never attaches to or stops a
/// pre-existing service. The model store is Ollama's normal local store.
class ManagedOllama {
  Process? _process;
  bool _closed=false;
  bool _starting=false;
  int? _port;
  int? get port=>_process==null?null:_port;
  static const recommendedModel='qwen3:4b-instruct';

  static List<String> candidates(Map<String,String> env,{required bool windows}){
    final separator=windows?';':':';
    final slash=windows?'\\':'/';
    final executable=windows?'ollama.exe':'ollama';
    return [
      if(windows&&env['LOCALAPPDATA']!=null) '${env['LOCALAPPDATA']}\\Programs\\Ollama\\ollama.exe',
      if(!windows) ...['/opt/homebrew/bin/ollama','/usr/local/bin/ollama','/Applications/Ollama.app/Contents/Resources/ollama'],
      for(final entry in (env['PATH']??'').split(separator))
        if(entry.trim().isNotEmpty) '${entry.replaceAll('"','')}$slash$executable',
    ];
  }
  static Future<String?> findExecutable()async{
    if(Platform.isWindows){
      final bundled=File('${File(Platform.resolvedExecutable).parent.path}\\ollama\\ollama.exe');
      if(await bundled.exists())return bundled.path;
    }
    for(final path in candidates(Platform.environment,windows:Platform.isWindows)){
      if(await File(path).exists())return path;
    }
    return null;
  }

  Future<int> start()async{
    if(_closed)throw const OllamaFailure('Motore chiuso.');
    if(_process!=null&&_port!=null)return _port!;
    if(_starting)throw const OllamaFailure('Avvio già in corso.');
    _starting=true;
    try{
      final executable=await findExecutable();
      if(executable==null)throw const OllamaFailure('Ollama non installato. Installa Ollama dal sito ufficiale e riprova.');
      if(_closed)throw const OllamaFailure('Avvio annullato.');
      final socket=await ServerSocket.bind(InternetAddress.loopbackIPv4,0);
      final port=socket.port;
      await socket.close();
      if(_closed)throw const OllamaFailure('Avvio annullato.');
      final process=await Process.start(executable,['serve'],environment:{
        'OLLAMA_HOST':'127.0.0.1:$port',
        'OLLAMA_NO_CLOUD':'1',
        if(Platform.isWindows&&Platform.environment['LOCALAPPDATA']!=null)
          'OLLAMA_MODELS':'${Platform.environment['LOCALAPPDATA']}\\MaestroAI\\models',
        'OLLAMA_ORIGINS':'http://127.0.0.1',
      },runInShell:false);
      if(_closed){process.kill();throw const OllamaFailure('Avvio annullato.');}
      _process=process;
      _port=port;
      // Drain both streams without retaining prompts or diagnostic logs.
      unawaited(process.stdout.drain<void>());
      unawaited(process.stderr.drain<void>());
      unawaited(process.exitCode.then((_) {
        if(identical(_process,process)){_process=null;_port=null;}
      }));
      for(var attempt=0;attempt<60;attempt++){
        if(_closed||!identical(_process,process))break;
        final probe=OllamaClient(port:port);
        try{
          await probe.models();
          if(!_closed&&identical(_process,process))return port;
        }catch(_){/* engine is still starting */}
        finally{probe.dispose();}
        await Future<void>.delayed(const Duration(milliseconds:250));
      }
      stop();
      throw const OllamaFailure('Impossibile avviare il motore dedicato. Verifica installazione e permessi.');
    } on OllamaFailure {rethrow;}
    catch(_){stop();throw const OllamaFailure('Avvio Ollama non riuscito.');}
    finally{_starting=false;}
  }

  void stop(){
    final process=_process;_process=null;_port=null;
    process?.kill();
  }
  void dispose(){_closed=true;stop();}
}
