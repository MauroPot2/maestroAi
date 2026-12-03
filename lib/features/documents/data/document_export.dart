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
    pw.Widget text(String s,{double size=12,bool bold=false})=>pw.Text(safe(s),style:pw.TextStyle(fontSize:size*(doc.largePrint?1.18:1),fontWeight:bold?pw.FontWeight.bold:pw.FontWeight.normal));
    result.addPage(pw.MultiPage(pageFormat:PdfPageFormat.a4,margin:const pw.EdgeInsets.all(42),maxPages:100,
      header:(context)=>pw.Container(padding:const pw.EdgeInsets.only(bottom:10),decoration:const pw.BoxDecoration(border:pw.Border(bottom:pw.BorderSide(color:PdfColors.grey400))),child:pw.Row(mainAxisAlignment:pw.MainAxisAlignment.spaceBetween,children:[text('${doc.subject} | Classe ${doc.grade}',size:10,bold:true),text(teacher?'SOLUZIONI DOCENTE':'SCHEDA ALUNNO',size:9)])),
      footer:(context)=>pw.Container(padding:const pw.EdgeInsets.only(top:8),decoration:const pw.BoxDecoration(border:pw.Border(top:pw.BorderSide(color:PdfColors.grey400))),child:pw.Row(mainAxisAlignment:pw.MainAxisAlignment.spaceBetween,children:[text('Maestro AI',size:9),text('Pagina ${context.pageNumber} di ${context.pagesCount}',size:9)])),
      build:(context)=>[
        pw.SizedBox(height:18),text(doc.title,size:26,bold:true),pw.SizedBox(height:16),
        if(!teacher&&doc.showName)text('Nome: _________________________    Data: __________'),
        pw.SizedBox(height:12),if(doc.instructions.isNotEmpty)pw.Container(width:double.infinity,padding:const pw.EdgeInsets.all(10),color:PdfColors.grey200,child:text(doc.instructions)),pw.SizedBox(height:18),
        for(var i=0;i<doc.blocks.length;i++)...[
          text(doc.blocks[i].isExercise?'${i+1}. ${doc.blocks[i].text}':doc.blocks[i].text,bold:true,size:doc.blocks[i].kind==BlockKind.heading?17:12),
          if(doc.blocks[i].cells.isNotEmpty)pw.Table(border:pw.TableBorder.all(color:PdfColors.grey500),children:[for(final row in doc.blocks[i].cells)pw.TableRow(children:[for(final cell in row)pw.Padding(padding:const pw.EdgeInsets.all(4),child:text(cell,size:10))])]),
          if(doc.blocks[i].imageData.isNotEmpty)pw.Center(child:pw.Image(pw.MemoryImage(base64Decode(doc.blocks[i].imageData)),width:350,height:220,fit:pw.BoxFit.contain)),
          for(final line in lines(doc.blocks[i],teacher).skip(1))if(doc.showPoints||!line.startsWith('Punti:'))text(line),
          if(!teacher&&doc.blocks[i].isExercise)pw.Container(height:doc.blocks[i].kind==BlockKind.drawing?115:doc.blocks[i].kind==BlockKind.openQuestion?48:24,margin:const pw.EdgeInsets.only(top:6),decoration:pw.BoxDecoration(border:pw.Border.all(color:PdfColors.grey400))),
          pw.SizedBox(height:16),
        ],
      ]));
    return result.save();
  }
  static String _xml(String s)=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;').replaceAll("'","&apos;").replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'),'');
  static Uint8List docx(DidacticDocument doc,bool teacher){
    final archive=Archive();
    void add(String name,String value){final bytes=utf8.encode('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>$value');archive.addFile(ArchiveFile(name,bytes.length,bytes));}
    String p(String value,{bool heading=false})=>value.split('\n').map((line)=>'<w:p><w:pPr><w:spacing w:after="180"/></w:pPr><w:r><w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri"/>${heading?'<w:b/>':''}<w:sz w:val="${heading?36:doc.largePrint?28:24}"/></w:rPr><w:t xml:space="preserve">${_xml(line)}</w:t></w:r></w:p>').join();
    final body=StringBuffer();
    final rels=StringBuffer();
    body.write(p(doc.title,heading:true));
    body.write(p('${doc.subject} | Classe ${doc.grade} | ${teacher?"Soluzioni docente":"Scheda alunno"}'));
    if(!teacher&&doc.showName)body.write(p('Nome: __________________ Data: __________'));
    body.write(p(doc.instructions));
    var imageIndex=0;
    for(var i=0;i<doc.blocks.length;i++){
      final b=doc.blocks[i];
      body.write(p(b.isExercise?'${i+1}. ${b.text}':b.text,heading:b.kind==BlockKind.heading));
      if(b.cells.isNotEmpty){
        body.write('<w:tbl><w:tblPr><w:tblW w:w="0" w:type="auto"/><w:tblBorders>${['top','left','bottom','right','insideH','insideV'].map((v)=>'<w:$v w:val="single" w:sz="4" w:color="808080"/>').join()}</w:tblBorders></w:tblPr><w:tblGrid>${List.filled(b.cells.first.length,'<w:gridCol/>').join()}</w:tblGrid>');
        for(final row in b.cells){body.write('<w:tr>${row.map((cell)=>'<w:tc><w:tcPr/><w:p><w:r><w:t xml:space="preserve">${_xml(cell)}</w:t></w:r></w:p></w:tc>').join()}</w:tr>');}
        body.write('</w:tbl>');
      }
      if(b.imageData.isNotEmpty){
        imageIndex++;
        final bytes=base64Decode(b.imageData);
        final data=ByteData.sublistView(bytes);
        final width=data.getUint32(16),height=data.getUint32(20);
        if(width==0||height==0||width>1000||height>1000)throw const FormatException('Dimensioni immagine non valide');
        final ratio=width/height;
        final cx=(ratio>=350/220?4445000:2794000*ratio).round();
        final cy=(cx/ratio).round();
        final rid='rId$imageIndex';
        final filename='image$imageIndex.png';
        archive.addFile(ArchiveFile('word/media/$filename',bytes.length,bytes));
        rels.write('<Relationship Id="$rid" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/$filename"/>');
        body.write('<w:p><w:r><w:drawing><wp:inline><wp:extent cx="$cx" cy="$cy"/><wp:docPr id="$imageIndex" name="Image $imageIndex"/><a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture"><pic:pic><pic:nvPicPr><pic:cNvPr id="$imageIndex" name="$filename"/><pic:cNvPicPr/></pic:nvPicPr><pic:blipFill><a:blip r:embed="$rid"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill><pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="$cx" cy="$cy"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r></w:p>');
      }
      for(final line in lines(b,teacher).skip(1)){if(doc.showPoints||!line.startsWith('Punti:'))body.write(p(line));}
      if(!teacher&&b.isExercise)body.write(p('________________________________'));
    }
    final content='<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture"><w:body>$body<w:sectPr><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134"/></w:sectPr></w:body></w:document>';
    add('[Content_Types].xml','<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Default Extension="png" ContentType="image/png"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>');
    add('_rels/.rels','<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>');
    add('word/document.xml',content);
    if(imageIndex>0)add('word/_rels/document.xml.rels','<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">$rels</Relationships>');
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }
}
