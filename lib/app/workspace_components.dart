import 'package:flutter/material.dart';

/// Shared desktop layout: readable content width and consistent vertical rhythm.
class WorkspaceContent extends StatelessWidget {
  const WorkspaceContent({required this.children,this.maxWidth=1120,super.key});
  final List<Widget> children;
  final double maxWidth;
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,c){
    final padding=c.maxWidth<600?16.0:24.0;
    return ListView(padding:EdgeInsets.symmetric(vertical:padding,horizontal:padding),children:[
      Center(child:ConstrainedBox(constraints:BoxConstraints(maxWidth:maxWidth),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:children))),
    ]);
  });
}
class WorkspaceSection extends StatelessWidget {
  const WorkspaceSection({required this.title,required this.children,this.subtitle,this.icon,super.key});
  final String title;
  final String? subtitle;
  final IconData? icon;
  final List<Widget> children;
  @override Widget build(BuildContext context)=>Card(child:Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      if(icon!=null)...[Icon(icon,color:Theme.of(context).colorScheme.primary),const SizedBox(width:12)],
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(title,style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w700)),
        if(subtitle!=null)...[const SizedBox(height:4),Text(subtitle!,style:Theme.of(context).textTheme.bodyMedium)],
      ])),
    ]),
    const SizedBox(height:16),
    for(var i=0;i<children.length;i++)...[if(i>0)const SizedBox(height:12),children[i]],
  ])));
}
class WorkspaceFields extends StatelessWidget {
  const WorkspaceFields({required this.children,this.minWidth=230,super.key});
  final List<Widget> children;
  final double minWidth;
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,c){
    final columns=c.maxWidth>=minWidth*2+16?2:1;
    final width=(c.maxWidth-(columns-1)*16)/columns;
    return Wrap(spacing:16,runSpacing:16,children:[for(final child in children)SizedBox(width:width,child:child)]);
  });
}
class WorkspaceEmpty extends StatelessWidget {
  const WorkspaceEmpty({required this.title,required this.description,required this.icon,super.key});
  final String title,description;
  final IconData icon;
  @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.symmetric(vertical:24,horizontal:12),child:Column(children:[
    Icon(icon,size:40,color:Theme.of(context).colorScheme.primary),const SizedBox(height:12),
    Text(title,style:Theme.of(context).textTheme.titleMedium,textAlign:TextAlign.center),const SizedBox(height:6),
    Text(description,textAlign:TextAlign.center),
  ]));
}
