import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'router.dart';
import 'maestro_theme.dart';

class MaestroApp extends ConsumerWidget {
  const MaestroApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'Maestro AI',
    debugShowCheckedModeBanner: false,
    theme: MaestroTheme.light(),
    routerConfig: ref.watch(routerProvider),
  );
}
