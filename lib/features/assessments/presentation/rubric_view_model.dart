import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/rubric_repository.dart';
import '../domain/rubric.dart';

final rubricRepositoryProvider = Provider<RubricRepository>((ref) => DemoRubricRepository());
final rubricViewModelProvider = Provider<Rubric>((ref) => ref.watch(rubricRepositoryProvider).referenceRubric());
