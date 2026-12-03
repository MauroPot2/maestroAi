import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:maestro_ai/features/profiles/data/profile_store.dart';
void main(){
  test('profiles authenticate independently and isolate database and backup paths',()async{
    final root=Directory.systemTemp.createTempSync('maestro-profiles-');
    final store=ProfileStore(root);
    addTearDown((){store.close();root.deleteSync(recursive:true);});
    final a=await store.create('Docente A','password-demo-A');
    final b=await store.create('Docente B','password-demo-B');
    expect(await store.authenticate(a.id,'password-demo-B'),isNull);
    expect((await store.authenticate(a.id,'password-demo-A'))?.id,a.id);
    expect(store.folder(a.id).path,isNot(store.folder(b.id).path));
    final dbA=await store.open(a,'password-demo-A'),dbB=await store.open(b,'password-demo-B');
    try{
      for(final table in ['schools','school_years','school_classes','students','identities']){
        expect(dbA.db.select('SELECT * FROM $table'),isEmpty);
        expect(dbB.db.select('SELECT * FROM $table'),isEmpty);
      }
      dbA.db.execute("INSERT INTO school_years VALUES ('2030/2031')");
      expect(dbB.db.select("SELECT * FROM school_years WHERE label='2030/2031'"),isEmpty);
      expect(dbA.db.select("SELECT * FROM school_years WHERE label='2030/2031'"),hasLength(1));
    }finally{dbA.close();dbB.close();}
    expect(store.all(),hasLength(2));
    final bytes=File('${store.folder(a.id).path}${Platform.pathSeparator}workspace.encrypted.sqlite').readAsBytesSync();
    expect(String.fromCharCodes(bytes.take(15)),isNot('SQLite format 3'));
    await store.changePassword(a.id,'password-demo-A','password-new-A');
    expect(await store.authenticate(a.id,'password-demo-A'),isNull);
    final reopened=await store.open(a,'password-new-A');
    expect(reopened.db.select("SELECT * FROM school_years WHERE label='2030/2031'"),hasLength(1));reopened.close();
  },timeout:const Timeout(Duration(minutes:2)));
  test('invalid profile path rejected',(){
    final root=Directory.systemTemp.createTempSync('maestro-profiles-');
    final store=ProfileStore(root);
    addTearDown((){store.close();root.deleteSync(recursive:true);});
    expect(()=>store.folder('../outside'),throwsArgumentError);
  });
}
