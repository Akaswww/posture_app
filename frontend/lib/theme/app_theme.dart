import 'package:flutter/material.dart';

class AppTheme {
  static const Color bgColor      = Color(0xFF0B0B0B);
  static const Color cardColor    = Color(0xFF1A1A1A);
  static const Color primaryBlue  = Color(0xFF00B8FF);
  static const Color textWhite    = Colors.white;
  static const Color textGrey     = Color(0xFF9A9A9A);
  static const Color successGreen = Color(0xFF00E676);
  static const Color errorRed     = Color(0xFFFF1744);
  static const Color warningAmber = Color(0xFFFFAB00);
  static const Color borderColor  = Color(0xFF2A2A2A);

  // Body part zone colors
  static const Color legColor      = Color(0xFF7C4DFF);
  static const Color armColor      = Color(0xFFFF6D00);
  static const Color coreColor     = Color(0xFF00BFA5);
  static const Color shoulderColor = Color(0xFF00B8FF);
  static const Color backColor     = Color(0xFFFFD600);

  static Color bodyPartColor(String part) {
    switch (part.toLowerCase()) {
      case 'leg':       return legColor;
      case 'arm':       return armColor;
      case 'core':      return coreColor;
      case 'shoulder':  return shoulderColor;
      case 'back':      return backColor;
      default:          return primaryBlue;
    }
  }

  static ThemeData darkTheme = ThemeData(
    scaffoldBackgroundColor: bgColor,
    brightness: Brightness.dark,
    fontFamily: "Roboto",
    colorScheme: const ColorScheme.dark(
      primary: primaryBlue,
      surface: cardColor,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: bgColor,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: textWhite, fontSize: 18,
        fontWeight: FontWeight.w700, letterSpacing: 1.2,
      ),
      iconTheme: IconThemeData(color: textWhite),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cardColor,
      border:         OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: borderColor)),
      enabledBorder:  OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: borderColor)),
      focusedBorder:  OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: primaryBlue, width: 1.5)),
      hintStyle: const TextStyle(color: textGrey),
      prefixIconColor: textGrey,
    ),
  );
}
