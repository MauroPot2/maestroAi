import 'package:flutter_riverpod/flutter_riverpod.dart';
class ProfileSession {
  const ProfileSession({required this.name,required this.directory,required this.signOut});
  final String name,directory;
  final void Function() signOut;
}
final profileSessionProvider=Provider<ProfileSession?>((ref)=>null);
