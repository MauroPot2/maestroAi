import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/maestro_app.dart';
import '../../../app/maestro_theme.dart';
import '../../../core/database/demo_database.dart';
import '../../documents/data/document_repository.dart';
import '../../documents/presentation/document_providers.dart';
import '../../assessments/data/sqlite_rubric_repository.dart';
import '../../assessments/presentation/rubric_view_model.dart';
import '../../assessments/data/sqlite_evaluation_repository.dart';
import '../../assessments/presentation/evaluation_view_model.dart';
import '../../school/data/sqlite_school_repository.dart';
import '../data/profile_store.dart';
import 'profile_session.dart';

class ProfileGate extends StatefulWidget {
  const ProfileGate({required this.store,super.key});
  final ProfileStore store;
  @override State<ProfileGate> createState()=>_ProfileGateState();
}
class _ProfileGateState extends State<ProfileGate>{
  TeacherProfile? active;
  DemoDatabase? database;
  ProviderContainer? container;
  bool busy=false;
  String? error;
  int failures=0;
  DateTime? retryAfter;
  final name=TextEditingController(),password=TextEditingController(),confirmation=TextEditingController();
  String? selected;
  bool creating=false;
  bool passwordVisible=false,confirmationVisible=false;
  Timer? idle;
  void activity(){if(active==null)return;idle?.cancel();idle=Timer(const Duration(minutes:10),signOut);}
  bool keyActivity(KeyEvent event){activity();return false;}
  @override void dispose(){
    idle?.cancel();HardwareKeyboard.instance.removeHandler(keyActivity);
    container?.dispose();database?.close();widget.store.close();
    name.dispose();password.dispose();confirmation.dispose();super.dispose();
  }
  void clear(){password.clear();confirmation.clear();name.clear();passwordVisible=false;confirmationVisible=false;}
  Future<void> unlock()async{
    if(busy)return;
    if(retryAfter!=null&&DateTime.now().isBefore(retryAfter!)){setState(()=>error='Attendi qualche secondo prima di riprovare.');return;}
    final pass=password.text;
    final create=creating||widget.store.all().isEmpty;
    if(create&&(pass!=confirmation.text||pass.length<12||pass.length>256||name.text.trim().isEmpty||name.text.trim().length>80)){
      setState(()=>error='Inserisci un nome valido e due password identiche di almeno 12 caratteri.');return;
    }
    if(!create&&selected==null){setState(()=>error='Seleziona un profilo.');return;}
    setState((){busy=true;error=null;});
    try{
      final profile=create?await widget.store.create(name.text,pass):await widget.store.authenticate(selected!,pass);
      if(!mounted)return;
      if(profile==null){
        failures++;
        retryAfter=DateTime.now().add(Duration(seconds:failures.clamp(1,10).toInt()));
        setState(()=>error='Password non corretta.');return;
      }
      final db=await widget.store.open(profile,pass);
      if(!mounted){db.close();return;}
      final scope=ProviderContainer(overrides:[
        profileSessionProvider.overrideWithValue(ProfileSession(name:profile.name,directory:widget.store.folder(profile.id).path,signOut:signOut,changePassword:(oldPassword,newPassword)=>widget.store.changePassword(profile.id,oldPassword,newPassword),createRecoveryCode:(password)=>widget.store.createRecoveryCode(profile.id,password))),
        documentRepositoryProvider.overrideWithValue(DocumentRepository(db)),
        rubricRepositoryProvider.overrideWithValue(SqliteRubricRepository(db)),
        schoolRepositoryProvider.overrideWithValue(SqliteSchoolRepository(db)),
        evaluationRepositoryProvider.overrideWithValue(SqliteEvaluationRepository(db)),
      ]);
      clear();failures=0;retryAfter=null;
      setState((){active=profile;database=db;container=scope;creating=false;selected=profile.id;});
      HardwareKeyboard.instance.addHandler(keyActivity);activity();
    }catch(_){if(mounted)setState(()=>error='Operazione non riuscita. Controlla il nome del profilo e l’archivio.');}
    finally{if(mounted){password.clear();confirmation.clear();setState((){busy=false;passwordVisible=false;confirmationVisible=false;});}}
  }
  void signOut(){
    if(active==null)return;
    idle?.cancel();HardwareKeyboard.instance.removeHandler(keyActivity);
    final oldScope=container;final oldDb=database;
    setState((){active=null;container=null;database=null;busy=false;error=null;});
    // Detach widgets before disposing their providers and database.
    WidgetsBinding.instance.addPostFrameCallback((_){oldScope?.dispose();oldDb?.close();});
  }
  Future<void> manageLockedProfile(BuildContext dialogContext,bool recover)async{
    if(busy||selected==null)return;
    final id=selected!;
    String secret='',next='',confirm='';
    final ok=await showDialog<bool>(context:dialogContext,builder:(context)=>AlertDialog(
      title:Text(recover?'Recupera password':'Elimina profilo'),
      scrollable:true,content:SizedBox(width:420,child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(recover?'Usa il codice di emergenza salvato in precedenza.':'Elimina definitivamente archivio e backup locali di questo profilo. Le copie esportate altrove non vengono rimosse.'),
        const SizedBox(height:16),
        TextField(obscureText:true,enableSuggestions:false,autocorrect:false,onChanged:(v)=>secret=v,decoration:InputDecoration(labelText:recover?'Codice di recupero':'Password attuale')),
        if(recover)...[
          const SizedBox(height:16),
          TextField(obscureText:true,enableSuggestions:false,autocorrect:false,onChanged:(v)=>next=v,decoration:const InputDecoration(labelText:'Nuova password')),
          const SizedBox(height:16),
          TextField(obscureText:true,enableSuggestions:false,autocorrect:false,onChanged:(v)=>confirm=v,decoration:const InputDecoration(labelText:'Conferma password')),
        ],
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(context,true),child:Text(recover?'Recupera':'Elimina definitivamente'))],
    ));
    if(!mounted||ok!=true)return;
    if(recover&&(next!=confirm||next.length<12)){setState(()=>error='Controlla la nuova password.');return;}
    setState(()=>busy=true);
    try{
      if(recover){await widget.store.recoverPassword(id,secret,next);}
      else{await widget.store.deleteProfile(id,secret);}
      if(mounted)setState((){if(!recover)selected=null;clear();error=recover?'Password aggiornata. Il codice utilizzato non è più valido.':'Profilo eliminato.';});
    }catch(_){if(mounted)setState(()=>error='Operazione non riuscita. Controlla credenziali e archivio.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context){
    if(active!=null)return Listener(onPointerDown:(_)=>activity(),onPointerMove:(_)=>activity(),onPointerSignal:(_)=>activity(),child:UncontrolledProviderScope(key:ValueKey(active!.id),container:container!,child:const MaestroApp()));
    final profiles=widget.store.all();
    final create=creating||profiles.isEmpty;
    return MaterialApp(debugShowCheckedModeBanner:false,title:'Maestro AI',theme:MaestroTheme.light(),home:Scaffold(
      body:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(32),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:460),child:Card(child:Padding(padding:const EdgeInsets.all(28),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        const Icon(Icons.school_outlined,size:56,color:MaestroTheme.teal),
        const SizedBox(height:12),Text('Maestro AI',textAlign:TextAlign.center,style:const TextStyle(fontSize:30,fontWeight:FontWeight.w700,color:MaestroTheme.navy)),
        const SizedBox(height:8),Text(create?'Crea il tuo profilo locale':'Accedi al tuo spazio di lavoro',textAlign:TextAlign.center),
        const SizedBox(height:20),
        if(create)TextField(controller:name,enabled:!busy,maxLength:80,decoration:const InputDecoration(labelText:'Nome docente',border:OutlineInputBorder()))
        else DropdownButtonFormField<String>(initialValue:profiles.any((p)=>p.id==selected)?selected:null,decoration:const InputDecoration(labelText:'Profilo docente',border:OutlineInputBorder()),items:[for(final p in profiles)DropdownMenuItem(value:p.id,child:Text(p.name))],onChanged:busy?null:(v)=>setState((){selected=v;password.clear();passwordVisible=false;error=null;})),
        const SizedBox(height:12),
        TextField(key:const ValueKey('profile-password'),controller:password,enabled:!busy,obscureText:!passwordVisible,enableSuggestions:false,autocorrect:false,decoration:InputDecoration(labelText:'Password',border:const OutlineInputBorder(),suffixIcon:IconButton(
          key:const ValueKey('toggle-profile-password'),
          tooltip:passwordVisible?'Nascondi password':'Mostra password',
          icon:Icon(passwordVisible?Icons.visibility_off:Icons.visibility),
          onPressed:busy?null:()=>setState(()=>passwordVisible=!passwordVisible),
        )),onSubmitted:(_){if(!create)unlock();}),
        if(create)...[const SizedBox(height:12),TextField(key:const ValueKey('profile-confirmation'),controller:confirmation,enabled:!busy,obscureText:!confirmationVisible,enableSuggestions:false,autocorrect:false,decoration:InputDecoration(labelText:'Conferma password (minimo 12 caratteri)',border:const OutlineInputBorder(),suffixIcon:IconButton(
          key:const ValueKey('toggle-profile-confirmation'),
          tooltip:confirmationVisible?'Nascondi conferma password':'Mostra conferma password',
          icon:Icon(confirmationVisible?Icons.visibility_off:Icons.visibility),
          onPressed:busy?null:()=>setState(()=>confirmationVisible=!confirmationVisible),
        )))],
        const SizedBox(height:16),FilledButton(onPressed:busy?null:unlock,child:Text(create?'Crea profilo':'Accedi')),
        if(profiles.isNotEmpty)TextButton(onPressed:busy?null:()=>setState((){creating=!creating;error=null;clear();}),child:Text(create?'Torna all’accesso':'Crea un altro profilo')),
        if(!create&&selected!=null)Builder(builder:(inner)=>Wrap(alignment:WrapAlignment.center,children:[TextButton(onPressed:busy?null:()=>manageLockedProfile(inner,true),child:const Text('Password dimenticata?')),TextButton(onPressed:busy?null:()=>manageLockedProfile(inner,false),child:const Text('Elimina profilo'))])),
        if(busy)const LinearProgressIndicator(),
        if(error!=null)Text(error!,style:const TextStyle(color:Colors.red)),
        if(widget.store.hasLegacy)const Padding(padding:EdgeInsets.only(top:12),child:Text('Archivio precedente conservato separatamente. Non viene importato automaticamente.')),
        const SizedBox(height:16),
        const Text('Il tuo archivio è protetto da una password. Configura il codice di recupero nelle impostazioni.',textAlign:TextAlign.center),
      ]))))))));
  }
}
