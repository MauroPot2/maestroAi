import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class WorkspaceShell extends StatelessWidget {
  const WorkspaceShell({required this.child, required this.location, super.key});
  final Widget child;
  final String location;

  static const destinations = <(String, String, IconData)>[
    ('/', 'Home', Icons.dashboard_outlined),
    ('/classes', 'Classi', Icons.groups_outlined),
    ('/evaluations', 'Valutazioni', Icons.assignment_outlined),
    ('/rubrics', 'Prospetti', Icons.fact_check_outlined),
    ('/assistant', 'Assistente AI', Icons.auto_awesome_outlined),
    ('/worksheets', 'Schede e verifiche', Icons.description_outlined),
    ('/lessons', 'Lezioni', Icons.calendar_month_outlined),
    ('/archive', 'Archivio', Icons.archive_outlined),
    ('/settings', 'Impostazioni', Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final selected = destinations.indexWhere((d) => d.$1 == location);
    return LayoutBuilder(builder: (context, constraints) {
      final extended = constraints.maxWidth >= 1050;
      return Scaffold(
        body: Row(children: [
          Material(
            color: colors.surfaceContainerLow,
            child: SizedBox(
              width: extended ? 224 : 80,
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.school_outlined, color: colors.primary, size: 28),
                    if (extended) ...[
                      const SizedBox(width: 8),
                      const Text('Maestro AI', style: TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ]),
                ),
                Expanded(child: ListView.builder(
                  itemCount: destinations.length,
                  itemBuilder: (context, index) {
                    final item = destinations[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      child: Tooltip(message: item.$2, child: ListTile(
                        key: ValueKey('nav-${item.$1}'),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        selected: selected == index,
                        selectedTileColor: colors.secondaryContainer,
                        leading: Icon(item.$3),
                        title: extended ? Text(item.$2) : null,
                        onTap: () => context.go(item.$1),
                      )),
                    );
                  },
                )),
                const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.lock_outline)),
              ]),
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: Column(children: [
            Container(
              width: double.infinity,
              color: colors.surfaceContainerLowest,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: const Text('Modalità locale · Dati dimostrativi'),
            ),
            Expanded(child: child),
          ])),
        ]),
      );
    });
  }
}
