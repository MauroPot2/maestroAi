import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maestro_ai/app/workspace_shell.dart';
import 'package:maestro_ai/features/profiles/data/profile_store.dart';
import 'package:maestro_ai/features/profiles/presentation/profile_gate.dart';
import 'package:maestro_ai/features/profiles/presentation/profile_session.dart';

void main(){
  testWidgets('profile switch fits compact and expanded sidebar',(tester)async{
    await tester.binding.setSurfaceSize(const Size(800,600));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    var signedOut=false;
    await tester.pumpWidget(ProviderScope(overrides:[
      profileSessionProvider.overrideWithValue(ProfileSession(name:'Docente test',directory:'unused',signOut:()=>signedOut=true,changePassword:(_,_)async{})),
    ],child:const MaterialApp(home:WorkspaceShell(location:'/',child:SizedBox()))));
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    expect(find.byKey(const ValueKey('profile-switch-compact')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('profile-switch-compact')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();
    expect(signedOut,isFalse);
    await tester.binding.setSurfaceSize(const Size(1280,800));
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    expect(find.byKey(const ValueKey('profile-switch-expanded')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('profile-switch-expanded')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Esci'));
    await tester.pumpAndSettle();
    expect(signedOut,isTrue);
  });

  testWidgets('password visibility defaults to hidden and can be toggled',(tester)async{
    final root=Directory.systemTemp.createTempSync('maestro-profile-ui-');
    addTearDown(()=>root.deleteSync(recursive:true));
    final store=ProfileStore(root);
    await tester.pumpWidget(ProfileGate(store:store));
    await tester.pumpAndSettle();
    final password=find.byKey(const ValueKey('profile-password'));
    final toggle=find.byKey(const ValueKey('toggle-profile-password'));
    expect(tester.widget<TextField>(password).obscureText,isTrue);
    await tester.enterText(password,'test-password-123');
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(password).obscureText,isFalse);
    expect(tester.widget<TextField>(password).controller!.text,'test-password-123');
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(password).obscureText,isTrue);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
