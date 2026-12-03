import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_radii.dart';
import 'app_typography.dart';

class AppTheme {
  AppTheme._();

  static const Color primaryGreen = AppColors.primary;
  static const Color lightGreen = AppColors.primarySoft;
  static const Color backgroundColor = AppColors.background;
  static const Color textColor = AppColors.text;

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,

      colorScheme:
          ColorScheme.fromSeed(
            seedColor: primaryGreen,
            brightness: Brightness.light,
          ).copyWith(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            secondary: AppColors.forest,
            surface: AppColors.surface,
            error: AppColors.danger,
          ),

      scaffoldBackgroundColor: backgroundColor,

      textTheme: const TextTheme(
        displaySmall: AppTypography.display,
        headlineSmall: AppTypography.headline,
        titleLarge: AppTypography.title,
        bodyMedium: AppTypography.body,
        labelMedium: AppTypography.label,
      ).apply(bodyColor: AppColors.text, displayColor: AppColors.text),

      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: textColor,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),

      dividerColor: AppColors.outline,

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.medium),
          borderSide: const BorderSide(color: Color(0xFFE0E5E0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.medium),
          borderSide: const BorderSide(color: Color(0xFFE0E5E0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.medium),
          borderSide: const BorderSide(color: primaryGreen, width: 1.5),
        ),
      ),
    );
  }
}
