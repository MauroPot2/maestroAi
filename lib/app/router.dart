import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/assessments/presentation/rubric_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, _) => const DashboardPage()),
    GoRoute(path: '/rubrics', builder: (_, _) => const RubricPage()),
  ]);
  ref.onDispose(router.dispose);
  return router;
});
