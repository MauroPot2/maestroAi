import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'features/profiles/data/profile_store.dart';
import 'features/profiles/presentation/profile_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try{
    final directory=await getApplicationSupportDirectory();
    await directory.create(recursive:true);
    runApp(ProfileGate(store:ProfileStore(directory)));
  }catch(_){
    runApp(const MaterialApp(home:Scaffold(body:Center(child:Text('Impossibile aprire i profili locali. Nessun dato è stato cancellato.')))));
  }
}
