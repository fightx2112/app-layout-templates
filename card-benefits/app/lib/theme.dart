import 'package:flutter/material.dart';

const ink = Color(0xFF10261F);
const lime = Color(0xFFC8F169);
const green = Color(0xFF0B5D47);
const ground = Color(0xFFF3F5F0);
const warn = Color(0xFF9A3412);

ThemeData appTheme() => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: green).copyWith(
          primary: green, onPrimary: Colors.white, surface: ground),
      scaffoldBackgroundColor: ground,
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE0E5DF)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(minimumSize: const Size(48, 48))),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48))),
    );
