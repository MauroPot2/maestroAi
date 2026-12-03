import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import '../database/demo_database.dart';

/// Authenticated encrypted logical backup. The active demo SQLite file is NOT encrypted.
class EncryptedBackup {
  static const _tables=['schools','school_years','identities','school_classes','students','rubric_versions','evaluations','evidence','transitions','didactic_documents','school_period_labels','enrollment_exits','extra_periods','enrollment_transfers','lessons','lesson_documents','document_templates','teacher_subjects','teaching_assignments','timetable_slots','timetable_exceptions','timetable_occurrences'];
  static const _columns=<String,List<String>>{
    'schools':['id','label'],
    'school_years':['label'],
    'identities':['id','alias'],
    'school_classes':['id','school_year','grade','section','school_id','group_id','archived'],
    'students':['id','class_id','alias','identity_id'],
    'rubric_versions':['id','version','source','levels_json'],
    'evaluations':['student_id','subject','period','judgment','rubric_id','rubric_version','descriptor'],
    'evidence':['id','student_id','subject','observation','recorded_at'],
    'transitions':['source_id','target_id','closed_at'],
    'didactic_documents':['id','payload','updated_at'],
    'school_period_labels':['school_id','school_year','first_label','final_label'],
    'enrollment_exits':['student_id','exited_at'],
    'extra_periods':['id','school_id','school_year','label','position'],
    'enrollment_transfers':['source_id','target_id','transferred_at'],
    'lessons':['id','class_id','day','start_min','end_min','subject','title','objectives','activities','status','notes','completed_at'],
    'lesson_documents':['lesson_id','document_id'],
    'document_templates':['id','payload','updated_at'],
    'teacher_subjects':['id','name','color','objectives'],
    'teaching_assignments':['id','class_id','subject_id'],
    'timetable_slots':['id','assignment_id','weekday','start_min','end_min','valid_from','valid_until'],
    'timetable_exceptions':['id','day','reason','slot_id'],
    'timetable_occurrences':['slot_id','day','lesson_id'],
  };
  static final _cipher=AesGcm.with256bits();
  static final _kdf=Pbkdf2(macAlgorithm:Hmac.sha256(),iterations:600000,bits:256);
  static final _aad=utf8.encode('maestro-demo-backup-v1');
  static Future<SecretKey> _key(String passphrase,List<int> salt) =>
    _kdf.deriveKey(secretKey:SecretKey(utf8.encode(passphrase)),nonce:salt);
  static Future<String> export(DemoDatabase database,String passphrase) async {
    if(passphrase.length<12)throw ArgumentError('Password di almeno 12 caratteri');
    final data=<String,dynamic>{};
    database.db.execute('BEGIN');
    try {
      for(final t in _tables) {
        data[t]=database.db.select('SELECT * FROM $t').map((r)=>[for(final c in _columns[t]!)r[c]]).toList();
      }
      database.db.execute('COMMIT');
    } catch(_){database.db.execute('ROLLBACK');rethrow;}
    final random=Random.secure();
    final salt=List.generate(16,(_)=>random.nextInt(256));
    final key=await _key(passphrase,salt);
    final box=await _cipher.encrypt(utf8.encode(jsonEncode(data)),secretKey:key,aad:_aad);
    final encoded=jsonEncode({'format':1,'salt':base64Encode(salt),'nonce':base64Encode(box.nonce),
      'ciphertext':base64Encode(box.cipherText),'tag':base64Encode(box.mac.bytes)});
    if(encoded.length>100000000)throw StateError('Backup troppo grande');
    return encoded;
  }
  static Future<void> restore(DemoDatabase database,String backup,String passphrase) async {
    if(backup.length>100000000)throw const FormatException('Backup troppo grande');
    final envelope=jsonDecode(backup) as Map<String,dynamic>;
    if(envelope['format']!=1)throw const FormatException('Formato non supportato');
    final salt=base64Decode(envelope['salt'] as String);
    final nonce=base64Decode(envelope['nonce'] as String);
    final tag=base64Decode(envelope['tag'] as String);
    if(salt.length!=16||nonce.length!=12||tag.length!=16)throw const FormatException('Header non valido');
    final key=await _key(passphrase,salt);
    final plain=await _cipher.decrypt(SecretBox(base64Decode(envelope['ciphertext'] as String),nonce:nonce,mac:Mac(tag)),secretKey:key,aad:_aad);
    final data=jsonDecode(utf8.decode(plain)) as Map<String,dynamic>;
    if(!data.containsKey('didactic_documents'))data['didactic_documents']=database.db.select('SELECT * FROM didactic_documents').map((r)=>[r['id'],r['payload'],r['updated_at']]).toList();
    data.putIfAbsent('school_period_labels',()=>[]);
    data.putIfAbsent('enrollment_exits',()=>[]);
    data.putIfAbsent('extra_periods',()=>[]);
    data.putIfAbsent('enrollment_transfers',()=>[]);
    data.putIfAbsent('lessons',()=>[]);
    data.putIfAbsent('lesson_documents',()=>[]);
    data.putIfAbsent('document_templates',()=>[]);
    for(final t in ['teacher_subjects','teaching_assignments','timetable_slots','timetable_exceptions','timetable_occurrences']){data.putIfAbsent(t,()=>[]);}
    if(data.length!=_tables.length||!_tables.every(data.containsKey))throw const FormatException('Schema non valido');
    database.db.execute('BEGIN IMMEDIATE');
    try {
      for(final t in _tables.reversed) {database.db.execute('DELETE FROM $t');}
      for(final t in _tables) {
        final cols=_columns[t]!;
        final placeholders=List.filled(cols.length,'?').join(',');
        for(final row in data[t] as List) {
          final values=List<Object?>.from(row as List);
          if(values.length!=cols.length)throw const FormatException('Riga non valida');
          database.db.execute('INSERT INTO $t(${cols.join(',')}) VALUES ($placeholders)',values);
        }
      }
      if(database.db.select('PRAGMA foreign_key_check').isNotEmpty)throw StateError('Archivio incoerente');
      database.db.execute('COMMIT');
    }catch(_){database.db.execute('ROLLBACK');rethrow;}
  }
}
