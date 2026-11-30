import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/assessments/presentation/evaluation_page.dart';
import '../features/assessments/presentation/rubric_page.dart';
import '../features/assistant/presentation/assistant_page.dart';
import '../features/school/presentation/classes_page.dart';
import 'workspace_shell.dart';
import 'workspace_placeholder.dart';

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
        GoRoute(path: '/worksheets', builder: (_, _) => const WorkspacePlaceholder(title: 'Schede e verifiche', description: 'Editor, soluzioni e stampa sono in sviluppo.')),
        GoRoute(path: '/lessons', builder: (_, _) => const WorkspacePlaceholder(title: 'Lezioni', description: 'Programmazione didattica in sviluppo.')),
        GoRoute(path: '/archive', builder: (_, _) => const WorkspacePlaceholder(title: 'Archivio storico', description: 'Consultazione dei percorsi conclusi in sviluppo.')),
        GoRoute(path: '/settings', builder: (_, _) => const WorkspacePlaceholder(title: 'Impostazioni', description: 'Archivio dimostrativo non cifrato. Ollama non collegato. Non inserire dati reali.')),
      ],
    ),
  ]);
  ref.onDispose(router.dispose);
  return router;
});
