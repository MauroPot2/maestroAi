import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';
import 'app/maestro_app.dart';
import 'features/documents/data/document_repository.dart';
import 'features/documents/presentation/document_providers.dart';
import 'features/assessments/data/sqlite_rubric_repository.dart';
import 'features/assessments/presentation/rubric_view_model.dart';
import 'core/database/demo_database.dart';
import 'features/assessments/data/sqlite_evaluation_repository.dart';
import 'features/assessments/presentation/evaluation_view_model.dart';
import 'features/school/data/sqlite_school_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final directory = await getApplicationSupportDirectory();
    await directory.create(recursive: true);
    final database = DemoDatabase(sqlite3.open('${directory.path}${Platform.pathSeparator}maestro_demo_v1.sqlite'));
    runApp(ProviderScope(overrides: [
      documentRepositoryProvider.overrideWithValue(DocumentRepository(database)),
      rubricRepositoryProvider.overrideWithValue(SqliteRubricRepository(database)),
      schoolRepositoryProvider.overrideWithValue(SqliteSchoolRepository(database)),
      evaluationRepositoryProvider.overrideWithValue(SqliteEvaluationRepository(database)),
    ], child: const MaestroApp()));
  } catch (_) {
    runApp(const MaterialApp(home: Scaffold(body: Center(child: Text(
      'Impossibile aprire l’archivio dimostrativo. Nessun dato è stato cancellato.',
    )))));
  }
}
