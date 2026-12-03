import 'package:flutter_riverpod/flutter_riverpod.dart';
class ProfileSession {
  const ProfileSession({required this.name,required this.directory,required this.signOut,required this.changePassword,this.createRecoveryCode});
  final String name,directory;
  final void Function() signOut;
  final Future<void> Function(String,String) changePassword;
  final Future<String> Function(String)? createRecoveryCode;
}
final profileSessionProvider=Provider<ProfileSession?>((ref)=>null);
