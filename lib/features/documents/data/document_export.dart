import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../domain/didactic_document.dart';

class DocumentExport {
  static List<String> lines(DidacticBlock b,bool teacher)=>[
    b.text,
    if(b.kind==BlockKind.multipleChoice)for(final option in b.options)'[ ] $option',
    if(b.kind==BlockKind.trueFalse)'[ ] Vero    [ ] Falso',
    if(b.isExercise&&teacher&&b.answer.isNotEmpty)'Soluzione: ${b.answer}',
    if(b.isExercise&&b.points>0)'Punti: ${b.points}',
  ];
  static Future<Uint8List> pdf(DidacticDocument doc,bool teacher)async{
    final result=pw.Document();
    // Built-in fonts are offline; normalize symbols unsupported by standard PDF fonts.
    String safe(String s)=>s.replaceAll('×','x').replaceAll('÷',':').replaceAll('−','-').replaceAll('’',"'").replaceAll('“','"').replaceAll('”','"').replaceAll('…','...');
    pw.Widget text(String s,{double size=12,bool bold=false})=>pw.Text(safe(s),style:pw.TextStyle(fontSize:size,fontWeight:bold?pw.FontWeight.bold:pw.FontWeight.normal));
    result.addPage(pw.MultiPage(pageFormat:PdfPageFormat.a4,margin:const pw.EdgeInsets.all(42),maxPages:100,
      header:(context)=>pw.Container(padding:const pw.EdgeInsets.only(bottom:10),decoration:const pw.BoxDecoration(border:pw.Border(bottom:pw.BorderSide(color:PdfColors.grey400))),child:pw.Row(mainAxisAlignment:pw.MainAxisAlignment.spaceBetween,children:[text('${doc.subject} | Classe ${doc.grade}',size:10,bold:true),text(teacher?'SOLUZIONI DOCENTE':'SCHEDA ALUNNO',size:9)])),
      footer:(context)=>pw.Container(padding:const pw.EdgeInsets.only(top:8),decoration:const pw.BoxDecoration(border:pw.Border(top:pw.BorderSide(color:PdfColors.grey400))),child:pw.Row(mainAxisAlignment:pw.MainAxisAlignment.spaceBetween,children:[text('Maestro AI',size:9),text('Pagina ${context.pageNumber} di ${context.pagesCount}',size:9)])),
      build:(context)=>[
        pw.SizedBox(height:18),text(doc.title,size:26,bold:true),pw.SizedBox(height:16),
        if(!teacher)text('Nome: _________________________    Data: __________'),
        pw.SizedBox(height:12),if(doc.instructions.isNotEmpty)pw.Container(width:double.infinity,padding:const pw.EdgeInsets.all(10),color:PdfColors.grey200,child:text(doc.instructions)),pw.SizedBox(height:18),
        for(var i=0;i<doc.blocks.length;i++)...[
          text('${i+1}. ${doc.blocks[i].text}',bold:true),
          for(final line in lines(doc.blocks[i],teacher).skip(1))text(line),
          if(!teacher&&doc.blocks[i].isExercise)pw.Container(height:doc.blocks[i].kind==BlockKind.drawing?115:doc.blocks[i].kind==BlockKind.openQuestion?48:24,margin:const pw.EdgeInsets.only(top:6),decoration:pw.BoxDecoration(border:pw.Border.all(color:PdfColors.grey400))),
          pw.SizedBox(height:16),
        ],
      ]));
    return result.save();
  }
  static String _xml(String s)=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;').replaceAll("'","&apos;").replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'),'');
  static Uint8List docx(DidacticDocument doc,bool teacher){
    String p(String value,{bool heading=false})=>value.split('\n').map((line)=>'<w:p><w:pPr><w:spacing w:after="180"/></w:pPr><w:r><w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri"/>${heading?"<w:b/><w:sz w:val=\"44\"/>":"<w:sz w:val=\"24\"/>"}</w:rPr><w:t xml:space="preserve">${_xml(line)}</w:t></w:r></w:p>').join();
    final content='<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>${p(doc.title,heading:true)}${p("${doc.subject} | Classe ${doc.grade} | ${teacher?"Soluzioni docente":"Scheda alunno"}")}${teacher?"":p("Nome: __________________ Data: __________")}${p(doc.instructions)}${[for(var i=0;i<doc.blocks.length;i++)p("${i+1}. ${lines(doc.blocks[i],teacher).join("\n")}")+(teacher||!doc.blocks[i].isExercise?"":p("________________________________"))].join()}<w:sectPr><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134"/></w:sectPr></w:body></w:document>';
    final archive=Archive();
    void add(String name,String value){final bytes=utf8.encode('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>$value');archive.addFile(ArchiveFile(name,bytes.length,bytes));}
    add('[Content_Types].xml','<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>');
    add('_rels/.rels','<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>');
    add('word/document.xml',content);
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }
}
