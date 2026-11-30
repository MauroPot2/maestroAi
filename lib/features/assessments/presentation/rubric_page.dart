import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'rubric_view_model.dart';

class RubricPage extends ConsumerWidget {
  const RubricPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rubric = ref.watch(rubricViewModelProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Prospetto dimostrativo'),
        leading: BackButton(onPressed: () => context.go('/'))),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        Text(rubric.source),
        const SizedBox(height: 16),
        for (final level in rubric.levels)
          Card(child: ListTile(title: Text(level.judgment.label),
            subtitle: Text(level.description))),
      ]),
    );
  }
}
