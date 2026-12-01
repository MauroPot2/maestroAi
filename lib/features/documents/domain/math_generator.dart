import 'dart:math';
import 'didactic_document.dart';

enum MathOperation {
  addition('Addizioni', '+'), subtraction('Sottrazioni', '-'),
  multiplication('Moltiplicazioni', '×'), division('Divisioni esatte', '÷');
  const MathOperation(this.label,this.symbol);
  final String label,symbol;
}

class MathGenerator {
  MathGenerator({Random? random}):_random=random??Random();
  final Random _random;
  DidacticDocument generate({required MathOperation operation,required int grade,required int count,required int difficulty}){
    if(grade<1||grade>5||count<5||count>30||difficulty<1||difficulty>3)throw ArgumentError('Parametri non validi');
    if(grade==1&&(operation==MathOperation.multiplication||operation==MathOperation.division))throw ArgumentError('Operazione non prevista per la prima');
    final limit=grade==1?10*difficulty:grade==2?30*difficulty:grade==3?100*difficulty:grade==4?300*difficulty:1000*difficulty;
    final blocks=<DidacticBlock>[];
    final used=<String>{};
    while(blocks.length<count){
      final a=1+_random.nextInt(limit),b=1+_random.nextInt(limit);
      final x=2+_random.nextInt(grade<=3?9:9*difficulty);
      final y=1+_random.nextInt(grade<=3?10:10*difficulty);
      final (left,right,result)=switch(operation){
        MathOperation.addition=>(a,b,a+b),
        MathOperation.subtraction=>(max(a,b),min(a,b),(a-b).abs()),
        MathOperation.multiplication=>(x,y,x*y),
        MathOperation.division=>(x*y,x,y),
      };
      final text='$left ${operation.symbol} $right =';
      if(!used.add(text))continue;
      blocks.add(DidacticBlock(kind:BlockKind.calculation,text:text,answer:'$result',points:1));
    }
    return DidacticDocument(title:operation.label,subject:'Matematica',grade:grade,instructions:'Esegui le operazioni e scrivi il risultato.',blocks:blocks);
  }
}

/// Recognizes simple binary integer operations only. Unknown syntax is not verified.
class MathCheck {
  static int? expected(String text){
    final match=RegExp(r'^\s*(?:Calcola\s*:?\s*)?(\d{1,6})\s*([+\-−×x*÷:/])\s*(\d{1,6})\s*(?:=\s*(?:_+|\?+)?)?\s*$',caseSensitive:false).firstMatch(text);
    if(match==null)return null;
    final a=int.parse(match[1]!),b=int.parse(match[3]!);
    return switch(match[2]){
      '+'=>a+b,'-'||'−'=>a-b,'×'||'x'||'X'||'*'=>a*b,
      '÷'||':'||'/'=>b!=0&&a%b==0?a~/b:null,_=>null,
    };
  }
  static bool? correct(DidacticBlock block){
    if(block.kind!=BlockKind.calculation)return null;
    final value=expected(block.text);
    return value==null?null:int.tryParse(block.answer.trim())==value;
  }
}
