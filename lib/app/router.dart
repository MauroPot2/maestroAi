import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/assessments/presentation/evaluation_page.dart';
import '../features/assessments/presentation/rubric_page.dart';
import '../features/assistant/presentation/assistant_page.dart';
import '../features/school/presentation/classes_page.dart';
import 'workspace_shell.dart';
import '../features/documents/presentation/documents_page.dart';
import '../features/settings/presentation/security_page.dart';
import '../features/lessons/presentation/lessons_page.dart';
import '../features/timetable/presentation/timetable_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(routes: [
    ShellRoute(
      builder: (context, state, child) => WorkspaceShell(location: state.uri.path, child: child),
      routes: [
        GoRoute(path: '/', builder: (_, _) => const DashboardPage()),
        GoRoute(path: '/classes', builder: (_, _) => const ClassesPage()),
        GoRoute(path: '/evaluations', builder: (_, _) => const EvaluationPage()),
        GoRoute(path: '/rubrics', builder: (_, _) => const RubricPage()),
        GoRoute(path: '/assistant', builder: (_, _) => const AssistantPage()),
        GoRoute(path: '/worksheets', builder: (_, _) => const DocumentsPage()),
        GoRoute(path: '/lessons', builder: (_, _) => const LessonsPage()),
        GoRoute(path: '/timetable', builder: (_, _) => const TimetablePage()),
        GoRoute(path: '/archive', builder: (_, _) => const ClassesPage(archived: true)),
        GoRoute(path: '/settings', builder: (_, _) => const SecurityPage()),
      ],
    ),
  ]);
  ref.onDispose(router.dispose);
  return router;
});
