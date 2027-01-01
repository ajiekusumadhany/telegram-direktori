import 'package:flutter/material.dart';

class DriveTheme {
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color searchPillColor = Color(0xFFEFF3F8);
  static const Color navIndicatorColor = Color(0xFFC2E7FF);
  static const Color cameraFabColor = Color(0xFFA8DAB5);
  static const Color newFabColor = Color(0xFFF0F4F9);
  static const Color primaryBlue = Color(0xFF0B57D0);
  static const Color textPrimary = Color(0xFF1F1F1F);
  static const Color textSecondary = Color(0xFF5E5E5E);
  static const Color dividerColor = Color(0xFFE0E3E7);

  static const Color docsBlue = Color(0xFF4285F4);
  static const Color slidesAmber = Color(0xFFFBBC04);
  static const Color sheetsGreen = Color(0xFF0F9D58);
  static const Color pdfRed = Color(0xFFEA4335);
  static const Color mediaPurple = Color(0xFF9334E6);
  static const Color folderGray = Color(0xFF5F6368);

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryBlue,
      brightness: Brightness.light,
      surface: surfaceWhite,
      primary: primaryBlue,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surfaceWhite,
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceWhite,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceWhite,
        indicatorColor: navIndicatorColor,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? textPrimary : textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? textPrimary : textSecondary,
          );
        }),
      ),
      dividerTheme: const DividerThemeData(
        color: dividerColor,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
