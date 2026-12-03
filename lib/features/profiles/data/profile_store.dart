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

/// Alpha: application login only. Profile databases are still plaintext.
class ProfileStore {
  ProfileStore(this.root):_index=sqlite3.open('${root.path}${Platform.pathSeparator}profiles.sqlite'){
    _index.execute('CREATE TABLE IF NOT EXISTS profiles (id TEXT PRIMARY KEY, name TEXT NOT NULL COLLATE NOCASE UNIQUE, salt TEXT NOT NULL, verifier TEXT NOT NULL)');
  }
  final Directory root;
  final Database _index;
  final _random=Random.secure();
  static final _kdf=Pbkdf2(macAlgorithm:Hmac.sha256(),iterations:600000,bits:256);
  List<int> _bytes(int n)=>List.generate(n,(_)=>_random.nextInt(256));
  static Future<List<int>> _derive(String password,List<int> salt)async=>(await _kdf.deriveKey(secretKey:SecretKey(utf8.encode(password)),nonce:salt)).extractBytes();
  static bool _equal(List<int> a,List<int> b){
    if(a.length!=b.length)return false;
    var difference=0;
    for(var i=0;i<a.length;i++){difference|=a[i]^b[i];}
    return difference==0;
  }
  List<TeacherProfile> all()=>_index.select('SELECT id,name FROM profiles ORDER BY name').map((r)=>TeacherProfile(r['id'] as String,r['name'] as String)).toList();
  bool get hasLegacy=>File('${root.path}${Platform.pathSeparator}maestro_demo_v1.sqlite').existsSync();
  Directory folder(String id){
    if(!RegExp(r'^[a-f0-9]{32}$').hasMatch(id))throw ArgumentError('Profilo non valido');
    return Directory('${root.path}${Platform.pathSeparator}profiles${Platform.pathSeparator}$id');
  }
  Future<TeacherProfile> create(String name,String password)async{
    name=name.trim();
    if(name.isEmpty||name.length>80||password.length<12||password.length>256)throw ArgumentError('Nome valido e password di almeno 12 caratteri richiesti.');
    final id=_bytes(16).map((v)=>v.toRadixString(16).padLeft(2,'0')).join();
    final salt=_bytes(16);
    final verifier=await _derive(password,salt);
    final dir=folder(id);
    // Create a new demo database; never silently assign the legacy archive.
    dir.createSync(recursive:true);
    try{
      final db=DemoDatabase(sqlite3.open('${dir.path}${Platform.pathSeparator}workspace.sqlite'));
      db.close();
      _index.execute('INSERT INTO profiles VALUES (?,?,?,?)',[id,name,base64Encode(salt),base64Encode(verifier)]);
      return TeacherProfile(id,name);
    }catch(_){dir.deleteSync(recursive:true);rethrow;}
  }
  Future<TeacherProfile?> authenticate(String id,String password)async{
    if(password.length>256)return null;
    final rows=_index.select('SELECT * FROM profiles WHERE id=?',[id]);
    if(rows.isEmpty)return null;
    final row=rows.single;
    final actual=await _derive(password,base64Decode(row['salt'] as String));
    return _equal(actual,base64Decode(row['verifier'] as String))?TeacherProfile(id,row['name'] as String):null;
  }
  DemoDatabase open(TeacherProfile profile){
    final file=File('${folder(profile.id).path}${Platform.pathSeparator}workspace.sqlite');
    if(!file.existsSync())throw StateError('Archivio profilo mancante');
    return DemoDatabase(sqlite3.open(file.path));
  }
  void close()=>_index.dispose();
}
