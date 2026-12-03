import 'dart:math';
import '../../../core/database/demo_database.dart';
import '../domain/didactic_document.dart';

class StoredDocument {
  const StoredDocument(this.id,this.document,this.updated);
  final String id;
  final DidacticDocument document;
  final DateTime updated;
}
class DocumentRepository {
  DocumentRepository(this.database);
  final DemoDatabase database;
  List<StoredDocument> all()=>database.db.select('SELECT * FROM didactic_documents ORDER BY updated_at DESC').map((r)=>StoredDocument(r['id'] as String,DidacticDocument.decode(r['payload'] as String),DateTime.parse(r['updated_at'] as String))).toList();
  String save(DidacticDocument document,{String? id}){
    final valid=DidacticDocument.decode(document.encode());
    final random=Random.secure();
    final key=id??List.generate(16,(_)=>random.nextInt(256).toRadixString(16).padLeft(2,'0')).join();
    database.db.execute('INSERT INTO didactic_documents VALUES (?,?,?) ON CONFLICT(id) DO UPDATE SET payload=excluded.payload,updated_at=excluded.updated_at',[key,valid.encode(),DateTime.now().toUtc().toIso8601String()]);
    return key;
  }
  List<StoredDocument> templates()=>database.db.select('SELECT * FROM document_templates ORDER BY updated_at DESC').map((r)=>StoredDocument(r['id'] as String,DidacticDocument.decode(r['payload'] as String),DateTime.parse(r['updated_at'] as String))).toList();
  String saveTemplate(DidacticDocument doc){
    final valid=DidacticDocument.decode(doc.encode());
    final random=Random.secure();
    final id=List.generate(16,(_)=>random.nextInt(256).toRadixString(16).padLeft(2,'0')).join();
    database.db.execute('INSERT INTO document_templates VALUES (?,?,?)',[id,valid.encode(),DateTime.now().toUtc().toIso8601String()]);
    return id;
  }
  void removeTemplate(String id)=>database.db.execute('DELETE FROM document_templates WHERE id=?',[id]);
  void remove(String id)=>database.db.execute('DELETE FROM didactic_documents WHERE id=?',[id]);
}
