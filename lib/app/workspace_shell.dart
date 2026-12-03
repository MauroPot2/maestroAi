import 'package:flutter/material.dart';
import 'maestro_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/profiles/presentation/profile_session.dart';

class WorkspaceShell extends ConsumerWidget {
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
    ('/lessons', 'Programmazione', Icons.calendar_month_outlined),
    ('/timetable', 'Il mio orario', Icons.schedule_outlined),
    ('/archive', 'Archivio', Icons.archive_outlined),
    ('/settings', 'Impostazioni', Icons.settings_outlined),
  ];

  Future<void> _confirmSignOut(BuildContext context,ProfileSession session)async{
    final yes=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(
      title:const Text('Cambiare profilo?'),
      content:const Text('Salva le modifiche prima di uscire. La sessione corrente verrà chiusa.'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Annulla')),
        FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Esci')),
      ],
    ));
    if(context.mounted&&yes==true)session.signOut();
  }

  @override
  Widget build(BuildContext context,WidgetRef ref) {
    final session=ref.watch(profileSessionProvider);
    final colors = Theme.of(context).colorScheme;
    final selected = destinations.indexWhere((d) => d.$1 == location);
    return LayoutBuilder(builder: (context, constraints) {
      final extended = constraints.maxWidth >= 1050;
      return Scaffold(
        body: Row(children: [
          Material(
            color: MaestroTheme.navy,
            child: SizedBox(
              width: extended ? 236 : 76,
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.school_outlined, color: const Color(0xFF9DDED4), size: 28),
                    if (extended) ...[
                      const SizedBox(width: 8),
                      const Text('Maestro AI', style: TextStyle(fontWeight: FontWeight.bold,color:Colors.white,fontSize:18)),
                    ],
                  ]),
                ),
                Expanded(child: ListView.builder(
                  itemCount: destinations.length,
                  itemBuilder: (context, index) {
                    final item = destinations[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      child: extended ? ListTile(
                        key: ValueKey('nav-${item.$1}'),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        selected: selected == index,
                        selectedTileColor: const Color(0xFF31505B),
                        textColor:const Color(0xFFE5EEF1),iconColor:const Color(0xFFB8CCD2),selectedColor:Colors.white,
                        leading: Icon(item.$3),
                        title: Text(item.$2),
                        onTap: () => context.go(item.$1),
                      ) : IconButton(key:ValueKey('nav-${item.$1}'),tooltip:item.$2,isSelected:selected==index,style:IconButton.styleFrom(backgroundColor:selected==index?const Color(0xFF31505B):Colors.transparent,foregroundColor:Colors.white,minimumSize:const Size(48,44)),icon:Icon(item.$3),onPressed:()=>context.go(item.$1)),
                    );
                  },
                )),
                if(session!=null)Padding(
                  padding:const EdgeInsets.all(8),
                  child:extended?ListTile(
                    key:const ValueKey('profile-switch-expanded'),
                    contentPadding:const EdgeInsets.symmetric(horizontal:8),
                    leading:const Icon(Icons.logout,color:Colors.white),
                    textColor:Colors.white,
                    title:Text(session.name,maxLines:1,overflow:TextOverflow.ellipsis),
                    subtitle:const Text('Cambia profilo'),
                    onTap:()=>_confirmSignOut(context,session),
                  ):IconButton(
                    key:const ValueKey('profile-switch-compact'),
                    tooltip:'Cambia profilo',
                    icon:const Icon(Icons.logout,color:Colors.white),
                    onPressed:()=>_confirmSignOut(context,session),
                  ),
                )else const Padding(padding:EdgeInsets.all(12),child:Icon(Icons.lock_outline,color:Colors.white)),
              ]),
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: Column(children: [
            Container(
              width: double.infinity,
              color: colors.surfaceContainerLowest,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(children:[const Icon(Icons.shield_outlined,size:18,color:MaestroTheme.teal),const SizedBox(width:8),Expanded(child:Text(session==null?'Modalità locale · Collaudo':'${session.name} · Modalità locale · Collaudo',maxLines:1,overflow:TextOverflow.ellipsis)),const Text('BETA 1.1',style:TextStyle(fontSize:11,fontWeight:FontWeight.w700,color:MaestroTheme.teal))]),
            ),
            Expanded(child: child),
          ])),
        ]),
      );
    });
  }
}
