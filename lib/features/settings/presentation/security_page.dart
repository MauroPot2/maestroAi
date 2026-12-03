import 'dart:io';
import 'dart:math';
import 'package:file_selector/file_selector.dart';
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
  bool busy=false;
  String message='';
  String? lastExport;
  static const _types=[XTypeGroup(label:'Backup Maestro AI',extensions:['maestrobackup','enc'])];
  Future<String?> askBackupPassword(bool restore)async{
    String pass='',confirm='';
    String? error;
    return showDialog<String>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(
      title:Text(restore?'Sblocca il backup':'Proteggi il backup'),
      scrollable:true,
      content:SizedBox(width:440,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text(restore?'Inserisci la password scelta quando hai creato il file.':'Scegli una password per questo file e custodiscila separatamente. Ti servirà anche su un altro computer.'),
        const SizedBox(height:16),
        TextField(obscureText:true,enableSuggestions:false,autocorrect:false,onChanged:(v)=>pass=v,decoration:const InputDecoration(labelText:'Password del backup')),
        if(!restore)...[const SizedBox(height:16),TextField(obscureText:true,enableSuggestions:false,autocorrect:false,onChanged:(v)=>confirm=v,decoration:const InputDecoration(labelText:'Conferma password'))],
        if(error!=null)...[const SizedBox(height:12),Text(error!,style:TextStyle(color:Theme.of(ctx).colorScheme.error))],
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Annulla')),FilledButton(onPressed:(){
        if(pass.length<12||pass.length>256||(!restore&&pass!=confirm)){update(()=>error='Usa da 12 a 256 caratteri e controlla la conferma.');return;}
        Navigator.pop(ctx,pass);
      },child:Text(restore?'Continua':'Proteggi file'))],
    )));
  }
  Future<void> run(bool restore)async{
    final repo=ref.read(schoolRepositoryProvider);
    final session=ref.read(profileSessionProvider);
    if(repo is! SqliteSchoolRepository||session==null||busy)return;
    setState((){busy=true;message='';});
    File? temp;
    try{
      if(restore){
        final selected=await openFile(acceptedTypeGroups:_types);
        if(!mounted||selected==null)return;
        if(await selected.length()>100000000)throw const FormatException('Backup troppo grande');
        if(!mounted)return;
        final pass=await askBackupPassword(true);
        if(!mounted||pass==null)return;
        final confirm=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
          title:const Text('Ripristinare questo archivio?'),
          content:Text('Il file ${selected.name} sostituirà i dati del profilo ${session.name}. Verrà prima creata una copia di sicurezza locale, protetta dalla password del backup appena inserita.'),
          actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Ripristina'))]));
        if(!mounted||confirm!=true)return;
        final incoming=await selected.readAsString();
        if(!mounted)return;
        // A distinct pre-restore safety copy, never overwrite a previous one.
        final stamp=DateTime.now().toUtc().microsecondsSinceEpoch;
        final safety=File('${session.directory}${Platform.pathSeparator}pre-restore-$stamp.maestrobackup');
        final data=await EncryptedBackup.export(repo.database,pass);
        if(!mounted)return;
        temp=File('${safety.path}.tmp');
        await temp.writeAsString(data,flush:true);
        await temp.rename(safety.path);temp=null;
        if(!mounted)return;
        await EncryptedBackup.restore(repo.database,incoming,pass);
        if(mounted){ref.invalidate(evaluationViewModelProvider);ref.invalidate(evidenceViewModelProvider);ref.invalidate(rubricViewModelProvider);setState(()=>message='Archivio ripristinato. Copia precedente: ${safety.path}');}
      }else{
        final pass=await askBackupPassword(false);
        if(!mounted||pass==null)return;
        final stamp=DateTime.now().toIso8601String().replaceAll(':','-').split('.').first;
        final location=await getSaveLocation(suggestedName:'MaestroAI_Backup_$stamp.maestrobackup',acceptedTypeGroups:const [XTypeGroup(label:'Backup Maestro AI',extensions:['maestrobackup'])]);
        if(!mounted||location==null)return;
        final path=location.path.toLowerCase().endsWith('.maestrobackup')?location.path:'${location.path}.maestrobackup';
        final file=File(path);
        if(await file.exists()){
          if(!mounted)return;
          final replace=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Sostituire il file esistente?'),content:Text(path),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Sostituisci'))]));
          if(!mounted||replace!=true)return;
        }
        final data=await EncryptedBackup.export(repo.database,pass);
        if(!mounted)return;
        final suffix=Random.secure().nextInt(1<<32).toRadixString(16);
        temp=File('$path.$suffix.tmp');
        await temp.writeAsString(data,flush:true);
        await temp.rename(path);temp=null;
        if(mounted)setState((){lastExport=path;message='Backup salvato. Puoi spostare il file dove preferisci.';});
      }
    }catch(_){if(mounted)setState(()=>message='Operazione non riuscita. Controlla password, spazio disponibile, permessi e integrità del file.');}
    finally{if(temp!=null){try{if(await temp.exists())await temp.delete();}catch(_){}}if(mounted)setState(()=>busy=false);}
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
      WorkspaceSection(title:'Backup locale',icon:Icons.backup_outlined,subtitle:'Esporta e importa un singolo file cifrato, anche su un altro computer',children:[
      const Text('Scegli dove salvare il file .maestrobackup. Conserva la password separatamente: non è recuperabile dall’app.'),
      FilledButton.icon(onPressed:busy||session==null?null:()=>run(false),icon:const Icon(Icons.save_alt),label:const Text('Esporta backup')),
      OutlinedButton.icon(onPressed:busy||session==null?null:()=>run(true),icon:const Icon(Icons.folder_open),label:const Text('Ripristina da file')),
      if(lastExport!=null)SelectableText('Ultima esportazione in questa sessione: $lastExport'),
      if(exists)SelectableText('Vecchio backup compatibile (.enc): ${backup!.path}'),
      ]),
      const WorkspaceSection(title:'Protezione dei dati',icon:Icons.shield_outlined,children:[Text('Archivio locale cifrato per profilo. Blocco automatico dopo 10 minuti di inattività. Le copie di backup sono manuali e protette da una password separata.'),Text('Collaudo: non inserire dati reali. Le eventuali vecchie copie non cifrate della migrazione restano separate.')]),
      if(busy)const LinearProgressIndicator(),
      Text(message),
    ]));
  }
}
