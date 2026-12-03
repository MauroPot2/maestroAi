import 'package:flutter_test/flutter_test.dart';
import 'package:maestro_ai/features/assistant/data/managed_ollama.dart';
void main(){
  test('discovers Windows application and path candidates',(){
    final values=ManagedOllama.candidates({'LOCALAPPDATA':r'C:\Users\teacher\AppData\Local','PATH':r'C:\tools;C:\bin'},windows:true);
    expect(values,contains(r'C:\Users\teacher\AppData\Local\Programs\Ollama\ollama.exe'));
    expect(values,contains(r'C:\tools\ollama.exe'));
  });
  test('discovers Homebrew on macOS without shell PATH',(){
    expect(ManagedOllama.candidates({},windows:false),contains('/opt/homebrew/bin/ollama'));
  });
  test('disposed engine cannot start',()async{
    final engine=ManagedOllama();engine.dispose();
    await expectLater(engine.start(),throwsException);
  });
}
