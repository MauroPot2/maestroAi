import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:sqlite3/sqlite3.dart';
import '../../../core/database/demo_database.dart';

class TeacherProfile {
  const TeacherProfile(this.id,this.name);
  final String id,name;
}
class ProfileStore {
  ProfileStore(this.root):_index=sqlite3.open('${root.path}${Platform.pathSeparator}profiles.sqlite'){
    _index.execute('CREATE TABLE IF NOT EXISTS profiles (id TEXT PRIMARY KEY, name TEXT NOT NULL COLLATE NOCASE UNIQUE, salt TEXT NOT NULL, verifier TEXT NOT NULL)');
    if(!_index.select('PRAGMA table_info(profiles)').any((r)=>r['name']=='wrapped_key')){
      _index.execute('ALTER TABLE profiles ADD COLUMN wrapped_key TEXT');
    }
    if(!_index.select('PRAGMA table_info(profiles)').any((r)=>r['name']=='recovery_key')){
      _index.execute('ALTER TABLE profiles ADD COLUMN recovery_key TEXT');
    }
  }
  final Directory root;
  final Database _index;
  final _random=Random.secure();
  static final _kdf=Pbkdf2(macAlgorithm:Hmac.sha256(),iterations:600000,bits:256);
  static final _cipher=AesGcm.with256bits();
  List<int> _bytes(int n)=>List.generate(n,(_)=>_random.nextInt(256));
  static Future<List<int>> _derive(String password,List<int> salt)async=>(await _kdf.deriveKey(secretKey:SecretKey(utf8.encode(password)),nonce:salt)).extractBytes();
  static bool _equal(List<int> a,List<int> b){
    if(a.length!=b.length)return false;
    var difference=0;
    for(var i=0;i<a.length;i++){difference|=a[i]^b[i];}
    return difference==0;
  }
  static String _hex(List<int> bytes)=>bytes.map((v)=>v.toRadixString(16).padLeft(2,'0')).join();
  static void _checkCipher(Database db){
    if(db.select('PRAGMA cipher_version').isEmpty)throw StateError('SQLCipher non disponibile: archivio bloccato.');
  }
  static Database _encrypted(String path,List<int> key){
    final db=sqlite3.open(path);
    try{
      _checkCipher(db);
      db.execute("PRAGMA key = \"x'${_hex(key)}'\"");
      db.execute('PRAGMA temp_store=MEMORY');
      db.select('SELECT count(*) FROM sqlite_master');
      return db;
    }catch(_){db.close();rethrow;}
  }
  List<TeacherProfile> all()=>_index.select('SELECT id,name FROM profiles ORDER BY name').map((r)=>TeacherProfile(r['id'] as String,r['name'] as String)).toList();
  bool get hasLegacy=>File('${root.path}${Platform.pathSeparator}maestro_demo_v1.sqlite').existsSync();
  Directory folder(String id){
    if(!RegExp(r'^[a-f0-9]{32}$').hasMatch(id))throw ArgumentError('Profilo non valido');
    return Directory('${root.path}${Platform.pathSeparator}profiles${Platform.pathSeparator}$id');
  }
  String _path(String id)=>'${folder(id).path}${Platform.pathSeparator}workspace.encrypted.sqlite';
  Future<String> _wrap(String id,String password,List<int> key)async{
    final salt=_bytes(16);
    final kek=await _derive(password,salt);
    final box=await _cipher.encrypt(key,secretKey:SecretKey(kek),aad:utf8.encode(id));
    return jsonEncode({'salt':base64Encode(salt),'nonce':base64Encode(box.nonce),'tag':base64Encode(box.mac.bytes),'data':base64Encode(box.cipherText)});
  }
  Future<List<int>> _unwrap(String id,String password,String envelope)async{
    final j=jsonDecode(envelope) as Map<String,dynamic>;
    final kek=await _derive(password,base64Decode(j['salt'] as String));
    return _cipher.decrypt(SecretBox(base64Decode(j['data'] as String),nonce:base64Decode(j['nonce'] as String),mac:Mac(base64Decode(j['tag'] as String))),secretKey:SecretKey(kek),aad:utf8.encode(id));
  }
  void _validatePassword(String password){
    if(password.length<12||password.length>256)throw ArgumentError('Password di almeno 12 caratteri.');
  }
  Future<TeacherProfile> create(String name,String password)async{
    name=name.trim();_validatePassword(password);
    if(name.isEmpty||name.length>80)throw ArgumentError('Nome non valido.');
    final id=_hex(_bytes(16)),salt=_bytes(16),key=_bytes(32);
    final verifier=await _derive(password,salt);
    final wrapped=await _wrap(id,password,key);
    final dir=folder(id);dir.createSync(recursive:true);
    try{
      final db=DemoDatabase(_encrypted(_path(id),key),seedExamples:false);db.close();
      _index.execute('INSERT INTO profiles(id,name,salt,verifier,wrapped_key) VALUES (?,?,?,?,?)',[id,name,base64Encode(salt),base64Encode(verifier),wrapped]);
      return TeacherProfile(id,name);
    }catch(_){dir.deleteSync(recursive:true);rethrow;}
    finally{key.fillRange(0,key.length,0);}
  }
  Future<TeacherProfile?> authenticate(String id,String password)async{
    if(password.length>256)return null;
    final rows=_index.select('SELECT * FROM profiles WHERE id=?',[id]);
    if(rows.isEmpty)return null;
    final row=rows.single;
    final actual=await _derive(password,base64Decode(row['salt'] as String));
    return _equal(actual,base64Decode(row['verifier'] as String))?TeacherProfile(id,row['name'] as String):null;
  }
  /// Legacy source is retained until explicit manual cleanup; never overwrite it.
  Future<DemoDatabase> open(TeacherProfile profile,String password)async{
    if(await authenticate(profile.id,password)==null)throw StateError('Accesso negato');
    final row=_index.select('SELECT wrapped_key FROM profiles WHERE id=?',[profile.id]).single;
    var wrapped=row['wrapped_key'] as String?;
    final path=_path(profile.id);
    if(wrapped==null){
      final old=File('${folder(profile.id).path}${Platform.pathSeparator}workspace.sqlite');
      if(!old.existsSync())throw StateError('Archivio precedente mancante');
      final key=_bytes(32);
      try{
        wrapped=await _wrap(profile.id,password,key);
        // Persist key envelope first; interrupted migration can resume.
        _index.execute('UPDATE profiles SET wrapped_key=? WHERE id=?',[wrapped,profile.id]);
      }finally{key.fillRange(0,key.length,0);}
    }
    final key=await _unwrap(profile.id,password,wrapped);
    try{
      if(!File(path).existsSync()){
        final old=File('${folder(profile.id).path}${Platform.pathSeparator}workspace.sqlite');
        if(!old.existsSync())throw StateError('Archivio mancante');
        final temp='$path.migrating';
        if(File(temp).existsSync())File(temp).deleteSync();
        final source=sqlite3.open(old.path);
        try{
          _checkCipher(source);
          final version=source.select('PRAGMA user_version').single['user_version'] as int;
          final escaped=temp.replaceAll("'","''");
          source.execute("ATTACH DATABASE '$escaped' AS encrypted KEY \"x'${_hex(key)}'\"");
          source.select("SELECT sqlcipher_export('encrypted')");
          source.execute('PRAGMA encrypted.user_version=$version');
          source.execute('DETACH DATABASE encrypted');
        }finally{source.close();}
        final check=_encrypted(temp,key);
        try{
          if(check.select('PRAGMA integrity_check').single.values.single!='ok')throw StateError('Migrazione non valida');
        }finally{check.close();}
        File(temp).renameSync(path);
      }
      return DemoDatabase(_encrypted(path,key),seedExamples:false);
    }finally{key.fillRange(0,key.length,0);}
  }
  Future<void> changePassword(String id,String oldPassword,String newPassword)async{
    _validatePassword(newPassword);
    if(await authenticate(id,oldPassword)==null)throw StateError('Password errata');
    final row=_index.select('SELECT wrapped_key FROM profiles WHERE id=?',[id]).single;
    final wrapped=row['wrapped_key'] as String?;
    if(wrapped==null)throw StateError('Apri prima il profilo');
    final key=await _unwrap(id,oldPassword,wrapped);
    try{
      final salt=_bytes(16),verifier=await _derive(newPassword,salt);
      final envelope=await _wrap(id,newPassword,key);
      _index.execute('UPDATE profiles SET salt=?,verifier=?,wrapped_key=? WHERE id=?',[base64Encode(salt),base64Encode(verifier),envelope,id]);
    }finally{key.fillRange(0,key.length,0);}
  }
  Future<String> createRecoveryCode(String id,String password)async{
    if(await authenticate(id,password)==null)throw StateError('Accesso negato');
    final envelope=_index.select('SELECT wrapped_key FROM profiles WHERE id=?',[id]).single['wrapped_key'] as String?;
    if(envelope==null)throw StateError('Apri prima il profilo');
    final key=await _unwrap(id,password,envelope);
    try{
      final code=_hex(_bytes(32));
      final wrapped=await _wrap(id,code,key);
      _index.execute('UPDATE profiles SET recovery_key=? WHERE id=?',[wrapped,id]);
      return code;
    }finally{key.fillRange(0,key.length,0);}
  }
  Future<void> recoverPassword(String id,String code,String password)async{
    _validatePassword(password);
    code=code.replaceAll(RegExp(r'[\s-]'),'').toLowerCase();
    if(!RegExp(r'^[a-f0-9]{64}$').hasMatch(code))throw ArgumentError('Codice non valido');
    final rows=_index.select('SELECT recovery_key FROM profiles WHERE id=?',[id]);
    if(rows.isEmpty||rows.single['recovery_key']==null)throw StateError('Recupero non configurato');
    final key=await _unwrap(id,code,rows.single['recovery_key'] as String);
    try{
      if(!File(_path(id)).existsSync())throw StateError('Archivio assente');
      final db=_encrypted(_path(id),key);db.close();
      final salt=_bytes(16),verifier=await _derive(password,salt);
      final wrapped=await _wrap(id,password,key);
      // Recovery code is single-use.
      _index.execute('UPDATE profiles SET salt=?,verifier=?,wrapped_key=?,recovery_key=NULL WHERE id=?',[base64Encode(salt),base64Encode(verifier),wrapped,id]);
    }finally{key.fillRange(0,key.length,0);}
  }
  /// Called only from the login screen, after explicit confirmation.
  Future<void> deleteProfile(String id,String password)async{
    if(await authenticate(id,password)==null)throw StateError('Accesso negato');
    final dir=folder(id);
    // Rename first so a failed index update can be rolled back.
    final pending=Directory('${dir.path}.deleted-${_hex(_bytes(8))}');
    if(dir.existsSync())dir.renameSync(pending.path);
    try{_index.execute('DELETE FROM profiles WHERE id=?',[id]);}
    catch(_){if(pending.existsSync())pending.renameSync(dir.path);rethrow;}
    if(pending.existsSync())pending.deleteSync(recursive:true);
  }
  void close()=>_index.close();
}
