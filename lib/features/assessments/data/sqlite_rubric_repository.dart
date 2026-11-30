import 'dart:convert';
import '../../../core/database/demo_database.dart';
import '../domain/rubric.dart';
import 'rubric_repository.dart';

class SqliteRubricRepository implements RubricRepository {
  SqliteRubricRepository(this.database);
  final DemoDatabase database;
  @override
  Rubric referenceRubric() {
    final rows=database.db.select("SELECT * FROM rubric_versions WHERE id='demo-reference' ORDER BY version DESC LIMIT 1");
    if(rows.isEmpty) return DemoRubricRepository().referenceRubric();
    final row=rows.single;
    final levels=(jsonDecode(row['levels_json'] as String) as List).map((v) {
      final item=v as Map<String,dynamic>;
      return RubricLevel(judgment:SyntheticJudgment.values.byName(item['judgment'] as String),description:item['description'] as String);
    }).toList();
    return Rubric(id:row['id'] as String,version:row['version'] as int,source:row['source'] as String,levels:levels);
  }
  void saveVersion(List<RubricLevel> levels,String source) {
    final previous=referenceRubric();
    if(source.trim().isEmpty) throw ArgumentError('Fonte obbligatoria');
    final rubric=Rubric(id:previous.id,version:previous.version+1,source:source.trim(),levels:levels);
    database.db.execute('INSERT INTO rubric_versions VALUES (?,?,?,?)',[rubric.id,rubric.version,rubric.source,
      jsonEncode(rubric.levels.map((l)=>{'judgment':l.judgment.name,'description':l.description}).toList())]);
  }
}
