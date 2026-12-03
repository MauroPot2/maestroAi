import 'dart:convert';

enum BlockKind {
  paragraph('Paragrafo'), openQuestion('Domanda aperta'), multipleChoice('Risposta multipla'),
  trueFalse('Vero o falso'), completion('Completamento'), calculation('Calcolo'),
  table('Tabella'), drawing('Disegno'), image('Immagine'), heading('Intestazione');
  const BlockKind(this.label);
  final String label;
}

class DidacticBlock {
  const DidacticBlock({required this.kind,required this.text,this.answer='',this.options=const [],this.points=0,this.cells=const [],this.imageData=''});
  final BlockKind kind;
  final String text;
  final String answer;
  final List<String> options;
  final int points;
  final List<List<String>> cells;
  final String imageData;
  bool get isExercise=>kind!=BlockKind.paragraph && kind!=BlockKind.table && kind!=BlockKind.image && kind!=BlockKind.heading;
  factory DidacticBlock.fromJson(Map<String,dynamic> j){
    final kind=BlockKind.values.byName(j['kind'] as String);
    final text=(j['text'] as String).trim();
    final answer=(j['answer'] as String).trim();
    final options=List<String>.unmodifiable((j['options'] as List).map((v)=>(v as String).trim()));
    final points=j['points'] as int;
    final cells=List<List<String>>.unmodifiable((j['cells'] as List? ?? []).map((r)=>List<String>.unmodifiable((r as List).map((v)=>v as String))));
    final imageData=j['imageData'] as String? ?? '';
    if(cells.isNotEmpty&&(kind!=BlockKind.table||cells.length>20||cells.first.isEmpty||cells.first.length>8||cells.any((r)=>r.length!=cells.first.length||r.any((v)=>v.length>300))))throw const FormatException('Tabella non valida');
    if(kind==BlockKind.image){
      if(imageData.isEmpty||imageData.length>1400000)throw const FormatException('Immagine troppo grande o assente');
      final bytes=base64Decode(imageData);
      if(bytes.length<24||bytes.length>1000000||bytes[0]!=137||bytes[1]!=80||bytes[2]!=78||bytes[3]!=71||bytes[4]!=13||bytes[5]!=10||bytes[6]!=26||bytes[7]!=10)throw const FormatException('Immagine PNG non valida');
      final width=(bytes[16]<<24)|(bytes[17]<<16)|(bytes[18]<<8)|bytes[19];
      final height=(bytes[20]<<24)|(bytes[21]<<16)|(bytes[22]<<8)|bytes[23];
      if(width<1||height<1||width>1000||height>1000)throw const FormatException('Dimensioni immagine non valide');
    }else if(imageData.isNotEmpty){throw const FormatException('Immagine inattesa');}
    if(text.isEmpty||text.length>3000||answer.length>1500||points<0||points>100||options.length>6||options.any((v)=>v.isEmpty||v.length>300))throw const FormatException('Blocco non valido');
    if(kind==BlockKind.multipleChoice&&(options.length<2||options.toSet().length!=options.length||!options.contains(answer)))throw const FormatException('Opzioni non valide');
    if(kind==BlockKind.trueFalse&&!['Vero','Falso'].contains(answer))throw const FormatException('Risposta vero/falso non valida');
    if(kind!=BlockKind.multipleChoice&&options.isNotEmpty)throw const FormatException('Opzioni inattese');
    if(kind!=BlockKind.paragraph&&kind!=BlockKind.table&&kind!=BlockKind.drawing&&kind!=BlockKind.image&&kind!=BlockKind.heading&&answer.isEmpty)throw const FormatException('Soluzione mancante');
    return DidacticBlock(kind:kind,text:text,answer:answer,options:options,points:points,cells:cells,imageData:imageData);
  }
  Map<String,dynamic> toJson()=>{'kind':kind.name,'text':text,'answer':answer,'options':options,'points':points,if(cells.isNotEmpty)'cells':cells,if(imageData.isNotEmpty)'imageData':imageData};
}

class DidacticDocument {
  DidacticDocument({required this.title,required this.subject,required this.grade,required this.instructions,required List<DidacticBlock> blocks,this.showName=true,this.showPoints=true,this.largePrint=false}):blocks=List.unmodifiable(blocks);
  final String title,subject,instructions;
  final int grade;
  final bool showName,showPoints,largePrint;
  final List<DidacticBlock> blocks;
  factory DidacticDocument.decode(String raw,{String? subject,int? grade,int? expectedCount}){
    if(raw.length>6000000)throw const FormatException('Documento troppo grande');
    final j=jsonDecode(raw) as Map<String,dynamic>;
    final title=(j['title'] as String).trim();
    final instructions=(j['instructions'] as String).trim();
    final s=subject??(j['subject'] as String);
    final g=grade??(j['grade'] as int);
    final blocks=(j['blocks'] as List).map((v)=>DidacticBlock.fromJson(v as Map<String,dynamic>)).toList();
    if(title.isEmpty||title.length>160||s.trim().isEmpty||g<1||g>5||instructions.length>2000||blocks.isEmpty||blocks.length>60)throw const FormatException('Documento non valido');
    if(expectedCount!=null&&blocks.where((b)=>b.isExercise).length!=expectedCount)throw const FormatException('Numero esercizi inatteso');
    return DidacticDocument(title:title,subject:s,grade:g,instructions:instructions,blocks:blocks,showName:j['showName'] as bool? ?? true,showPoints:j['showPoints'] as bool? ?? true,largePrint:j['largePrint'] as bool? ?? false);
  }
  String encode()=>jsonEncode({'title':title,'subject':subject,'grade':grade,'instructions':instructions,'showName':showName,'showPoints':showPoints,'largePrint':largePrint,'blocks':blocks.map((b)=>b.toJson()).toList()});
  static Map<String,dynamic> get blockSchema=>{'type':'object','additionalProperties':false,'properties':{
    'kind':{'type':'string','enum':BlockKind.values.where((v)=>v!=BlockKind.image&&v!=BlockKind.heading).map((v)=>v.name).toList()},
    'text':{'type':'string'},'answer':{'type':'string'},'options':{'type':'array','items':{'type':'string'},'maxItems':6},
    'points':{'type':'integer','minimum':0,'maximum':100}},'required':['kind','text','answer','options','points']};
  static Map<String,dynamic> get schema=>{'type':'object','additionalProperties':false,'properties':{
    'title':{'type':'string'},'subject':{'type':'string'},'grade':{'type':'integer','minimum':1,'maximum':5},
    'instructions':{'type':'string'},'blocks':{'type':'array','items':blockSchema,'minItems':1,'maxItems':60}},
    'required':['title','subject','grade','instructions','blocks']};
}
