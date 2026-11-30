import 'package:flutter/material.dart';

class WorkspacePlaceholder extends StatelessWidget {
  const WorkspacePlaceholder({required this.title, required this.description, super.key});
  final String title;
  final String description;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title), automaticallyImplyLeading: false),
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(description),
    ),
  );
}
