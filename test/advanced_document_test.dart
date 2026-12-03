import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:archive/archive.dart';
import 'package:image/image.dart' as img;
import 'package:maestro_ai/core/database/demo_database.dart';
import 'package:maestro_ai/features/documents/domain/didactic_document.dart';
import 'package:maestro_ai/features/documents/data/document_export.dart';
import 'package:maestro_ai/features/documents/data/document_repository.dart';
void main(){
 test('table, local image and layout roundtrip and export',()async{
  final png=base64Encode(img.encodePng(img.Image(width:20,height:10)));
  final doc=DidacticDocument(title:'Demo',subject:'Scienze',grade:3,instructions:'',showName:false,showPoints:false,largePrint:true,blocks:[
    const DidacticBlock(kind:BlockKind.heading,text:'Osserva'),
    const DidacticBlock(kind:BlockKind.table,text:'Tabella',cells:[['A','B'],['1','2']]),
    DidacticBlock(kind:BlockKind.image,text:'Figura',imageData:png),
    const DidacticBlock(kind:BlockKind.openQuestion,text:'Rispondi',answer:'SECRET-DEMO',points:2),
  ]);
  final decoded=DidacticDocument.decode(doc.encode(),expectedCount:1);
  expect(decoded.largePrint,isTrue);
  expect(decoded.blocks[1].cells[1],['1','2']);
  final zip=ZipDecoder().decodeBytes(DocumentExport.docx(decoded,false));
  final xml=utf8.decode(zip.findFile('word/document.xml')!.content as List<int>);
  expect(xml,contains('<w:tbl>'));
  expect(xml,contains('r:embed="rId1"'));
  expect(xml,isNot(contains('SECRET-DEMO')));
  expect(xml,isNot(contains('Punti:')));
  expect(xml,isNot(contains('Nome:')));
  expect(zip.findFile('word/media/image1.png'),isNotNull);
  expect(zip.findFile('word/_rels/document.xml.rels'),isNotNull);
  expect(await DocumentExport.pdf(decoded,false),isNotEmpty);
  final db=DemoDatabase(sqlite3.openInMemory());addTearDown(db.close);
  final repo=DocumentRepository(db);
  final template=repo.saveTemplate(decoded);
  expect(repo.all(),isEmpty);
  repo.save(repo.templates().single.document);
  repo.removeTemplate(template);
  expect(repo.all(),hasLength(1));
 });
 test('ragged table rejected',(){
  expect(()=>DidacticBlock.fromJson({'kind':'table','text':'Demo','answer':'','options':[],'points':0,'cells':[['a'],['b','c']]}),throwsFormatException);
 });
}
