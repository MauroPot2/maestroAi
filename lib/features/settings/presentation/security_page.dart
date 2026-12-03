import 'dart:io';
import 'package:flutter/material.dart';
import '../../../app/workspace_components.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../profiles/presentation/profile_session.dart';
import '../../../core/security/encrypted_backup.dart';
import '../../school/data/sqlite_school_repository.dart';
import '../../assessments/presentation/evaluation_view_model.dart';
import '../../assessments/presentation/rubric_view_model.dart';

class SecurityPage extends ConsumerStatefulWidget {
  const SecurityPage({super.key});
  @override
  ConsumerState<SecurityPage> createState()=>_SecurityPageState();
}
class _SecurityPageState extends ConsumerState<SecurityPage>{
  final password=TextEditingController();
  bool busy=false;
  String message='';
  @override
  void dispose(){password.dispose();super.dispose();}
  Future<void> run(bool restore) async {
    final repo=ref.read(schoolRepositoryProvider);
    final session=ref.read(profileSessionProvider);
    if(repo is! SqliteSchoolRepository||session==null)return;
    if(password.text.length<12){setState(()=>message='Usa almeno 12 caratteri.');return;}
    if(restore){
      final confirm=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(
        title:const Text('Sostituire l’archivio demo?'),content:const Text('Il ripristino sostituisce i dati dimostrativi attuali.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Ripristina'))]));
      if(!mounted||confirm!=true)return;
    }
    setState(()=>busy=true);
    final pass=password.text;password.clear();
    try{
      final file=File('${session.directory}${Platform.pathSeparator}maestro_demo_backup.enc');
      if(restore){
        await EncryptedBackup.restore(repo.database,await file.readAsString(),pass);
        if(mounted){ref.invalidate(evaluationViewModelProvider);ref.invalidate(evidenceViewModelProvider);ref.invalidate(rubricViewModelProvider);}
      }else{
        final data=await EncryptedBackup.export(repo.database,pass);
        final temp=File('${file.path}.tmp');
        await temp.writeAsString(data,flush:true);
        await temp.rename(file.path);
      }
      if(mounted)setState(()=>message=restore?'Archivio demo ripristinato.':'Backup cifrato: ${file.path}');
    }catch(_){if(mounted)setState(()=>message='Operazione non riuscita. Verifica password e archivio.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> changePassword()async{
    final session=ref.read(profileSessionProvider);if(session==null)return;
    String old='',next='',confirm='';
    final ok=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(title:const Text('Modifica password'),scrollable:true,content:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(obscureText:true,onChanged:(v)=>old=v,decoration:const InputDecoration(labelText:'Password attuale')),
      const SizedBox(height:16),
      TextField(obscureText:true,onChanged:(v)=>next=v,decoration:const InputDecoration(labelText:'Nuova password (minimo 12 caratteri)')),
      const SizedBox(height:16),
      TextField(obscureText:true,onChanged:(v)=>confirm=v,decoration:const InputDecoration(labelText:'Conferma password')),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Conferma'))]));
    if(!mounted||ok!=true)return;
    if(next!=confirm||next.length<12){setState(()=>message='Controlla la nuova password.');return;}
    setState(()=>busy=true);
    try{await session.changePassword(old,next);if(mounted)setState(()=>message='Password aggiornata.');}
    catch(_){if(mounted)setState(()=>message='Modifica non riuscita.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> recovery()async{
    final create=ref.read(profileSessionProvider)?.createRecoveryCode;
    if(create==null)return;
    String pass='';
    final yes=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(title:const Text('Genera codice di emergenza'),scrollable:true,content:Column(mainAxisSize:MainAxisSize.min,children:[
      const Text('Il nuovo codice annulla quello precedente. Conservalo fuori dal computer in un luogo sicuro.'),
      TextField(obscureText:true,onChanged:(v)=>pass=v,decoration:const InputDecoration(labelText:'Password attuale')),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Genera'))]));
    if(!mounted||yes!=true)return;
    setState(()=>busy=true);
    try{
      final code=await create(pass);
      if(!mounted)return;
      await showDialog<void>(context:context,builder:(context)=>AlertDialog(title:const Text('Conserva questo codice'),scrollable:true,content:Column(mainAxisSize:MainAxisSize.min,children:[const Text('Mostrato solo ora. Copialo e custodiscilo separatamente.'),SelectableText(RegExp(r'.{1,8}').allMatches(code).map((m)=>m.group(0)!).join('-'))]),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Chiudi'))]));
    }catch(_){if(mounted)setState(()=>message='Generazione non riuscita.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override
  Widget build(BuildContext context){
    final session=ref.watch(profileSessionProvider);
    final backup=session==null?null:File('${session.directory}${Platform.pathSeparator}maestro_demo_backup.enc');
    final exists=backup?.existsSync()??false;
    return Scaffold(appBar:AppBar(title:const Text('Sicurezza e backup'),automaticallyImplyLeading:false),
    body:WorkspaceContent(maxWidth:840,children:[
      WorkspaceSection(title:'Il tuo profilo',icon:Icons.person_outline,subtitle:session?.name??'Nessun profilo attivo',children:[
      ListTile(leading:const Icon(Icons.lock_outline),title:const Text('Password di accesso'),subtitle:const Text('Modifica le credenziali del docente'),onTap:busy||session==null?null:changePassword,trailing:const Icon(Icons.chevron_right)),
      ListTile(leading:const Icon(Icons.key_outlined),title:const Text('Codice di recupero'),subtitle:const Text('Conservalo in un luogo sicuro, fuori dal computer'),onTap:busy||session==null?null:recovery,trailing:const Icon(Icons.chevron_right)),
      ]),
      WorkspaceSection(title:'Backup locale',icon:Icons.backup_outlined,subtitle:exists?'Ultimo salvataggio: ${backup!.lastModifiedSync().toLocal().toString().substring(0,16)}':'Nessun backup trovato',children:[
      const Text('Backup locale cifrato AES-256-GCM. La password non viene conservata. Una password persa non è recuperabile.'),
      TextField(controller:password,obscureText:true,enabled:!busy,decoration:const InputDecoration(labelText:'Password backup (minimo 12 caratteri)')),
      const SizedBox(height:12),
      FilledButton(onPressed:busy?null:()=>run(false),child:const Text('Crea backup')),
      OutlinedButton(onPressed:busy||!exists?null:()=>run(true),child:const Text('Ripristina backup')),
      ]),
      const WorkspaceSection(title:'Protezione dei dati',icon:Icons.shield_outlined,children:[Text('Archivio locale cifrato per profilo. Blocco automatico dopo 10 minuti di inattività. Le copie di backup sono manuali e protette da una password separata.'),Text('Collaudo: non inserire dati reali. Le eventuali vecchie copie non cifrate della migrazione restano separate.')]),
      if(busy)const LinearProgressIndicator(),
      Text(message),
    ]));
  }
}
