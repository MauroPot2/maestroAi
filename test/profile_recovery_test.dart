import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:maestro_ai/features/profiles/data/profile_store.dart';
void main(){
  test('one-time recovery and authenticated deletion',()async{
    final root=Directory.systemTemp.createTempSync('maestro-recovery-');
    final store=ProfileStore(root);
    addTearDown((){store.close();root.deleteSync(recursive:true);});
    final p=await store.create('Demo','password-demo-123');
    final code=await store.createRecoveryCode(p.id,'password-demo-123');
    expect(code.length,64);
    await store.recoverPassword(p.id,code,'password-new-123');
    expect(await store.authenticate(p.id,'password-demo-123'),isNull);
    await expectLater(store.recoverPassword(p.id,code,'password-other-123'),throwsStateError);
    final db=await store.open(p,'password-new-123');db.close();
    await expectLater(store.deleteProfile(p.id,'wrong'),throwsStateError);
    await store.deleteProfile(p.id,'password-new-123');
    expect(store.all(),isEmpty);
    expect(store.folder(p.id).existsSync(),isFalse);
  },timeout:const Timeout(Duration(minutes:3)));
}
