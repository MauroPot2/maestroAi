import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:maestro_ai/features/documents/domain/math_generator.dart';
import 'package:maestro_ai/features/documents/domain/didactic_document.dart';
void main(){
  test('all supported grades and operations produce distinct correct exercises',(){
    for(var grade=1;grade<=5;grade++){
      for(final op in MathOperation.values){
        if(grade==1&&(op==MathOperation.multiplication||op==MathOperation.division))continue;
        for(var level=1;level<=3;level++){
          final doc=MathGenerator(random:Random(42)).generate(operation:op,grade:grade,count:30,difficulty:level);
          expect(doc.blocks.length,30);
          expect(doc.blocks.map((b)=>b.text).toSet().length,30);
          expect(doc.blocks.every((b)=>MathCheck.correct(b)==true),isTrue);
        }
      }
    }
  });
  test('recognizes integer arithmetic and rejects wrong answers',(){
    expect(MathCheck.expected('Calcola 12 × 3 ='),36);
    expect(MathCheck.expected('10 ÷ 3 ='),isNull);
    expect(MathCheck.expected('2 + 3 × 4'),isNull);
    expect(MathCheck.correct(const DidacticBlock(kind:BlockKind.calculation,text:'4 x 5 =',answer:'21')),isFalse);
  });
}
