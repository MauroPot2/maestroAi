import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:archive/archive.dart';
import 'package:maestro_ai/core/database/demo_database.dart';
import 'package:maestro_ai/features/documents/domain/didactic_document.dart';
import 'package:maestro_ai/features/documents/data/document_repository.dart';
import 'package:maestro_ai/features/documents/data/document_export.dart';
void main(){
  final doc=DidacticDocument(title:'Calcoli',subject:'Matematica',grade:3,instructions:'Calcola',blocks:const [DidacticBlock(kind:BlockKind.calculation,text:'3 x 4',answer:'SOLUZIONE-12',points:1)]);
  test('validates count and roundtrips',(){
    expect(DidacticDocument.decode(doc.encode(),expectedCount:1).blocks.single.answer,'SOLUZIONE-12');
    expect(()=>DidacticDocument.decode(doc.encode(),expectedCount:2),throwsFormatException);
  });
  test('archive saves and updates without duplicate',(){
    final db=DemoDatabase(sqlite3.openInMemory());addTearDown(db.close);
    final repo=DocumentRepository(db);final id=repo.save(doc);repo.save(doc,id:id);
    expect(repo.all(),hasLength(1));repo.remove(id);expect(repo.all(),isEmpty);
  });
  test('student export omits solution',()async{
    expect(DocumentExport.lines(doc.blocks.single,false).join(),isNot(contains('SOLUZIONE-12')));
    final zip=ZipDecoder().decodeBytes(DocumentExport.docx(doc,false));
    final xml=utf8.decode(zip.findFile('word/document.xml')!.content as List<int>);
    expect(xml,isNot(contains('SOLUZIONE-12')));
    expect(await DocumentExport.pdf(doc,false),isNotEmpty);
  });
}
