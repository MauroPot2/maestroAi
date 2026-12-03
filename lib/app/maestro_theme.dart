import 'package:flutter/material.dart';

abstract final class MaestroTheme {
  static const navy=Color(0xFF182A3A);
  static const teal=Color(0xFF126C68);
  static const canvas=Color(0xFFF3F6F8);
  static ThemeData light(){
    final colors=ColorScheme.fromSeed(seedColor:teal,brightness:Brightness.light,surface:Colors.white);
    final base=ThemeData(useMaterial3:true,colorScheme:colors);
    final outline=OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:const BorderSide(color:Color(0xFFD4DEE5)));
    return base.copyWith(
      scaffoldBackgroundColor:canvas,
      textTheme:base.textTheme.apply(bodyColor:navy,displayColor:navy),
      appBarTheme:const AppBarTheme(backgroundColor:canvas,surfaceTintColor:Colors.transparent,elevation:0,titleSpacing:24,titleTextStyle:TextStyle(color:navy,fontSize:23,fontWeight:FontWeight.w700)),
      cardTheme:CardThemeData(color:Colors.white,surfaceTintColor:Colors.transparent,elevation:0,margin:const EdgeInsets.symmetric(vertical:6),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14),side:const BorderSide(color:Color(0xFFDCE4E9)))),
      inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:Colors.white,border:outline,enabledBorder:outline,focusedBorder:outline.copyWith(borderSide:const BorderSide(color:teal,width:2)),contentPadding:const EdgeInsets.symmetric(horizontal:14,vertical:15)),
      filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(minimumSize:const Size(0,44),padding:const EdgeInsets.symmetric(horizontal:18,vertical:12),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)))),
      outlinedButtonTheme:OutlinedButtonThemeData(style:OutlinedButton.styleFrom(minimumSize:const Size(0,44),padding:const EdgeInsets.symmetric(horizontal:16,vertical:12),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)))),
      dialogTheme:DialogThemeData(backgroundColor:Colors.white,surfaceTintColor:Colors.transparent,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18))),
      dividerTheme:const DividerThemeData(color:Color(0xFFDCE4E9)),
      listTileTheme:const ListTileThemeData(minVerticalPadding:10),
    );
  }
}
