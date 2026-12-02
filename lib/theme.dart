import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const yellow = Color(0xFFFFC107);
  static const yellowLight = Color(0xFFFFE082);
  static const black = Color(0xFF111111);
  static const white = Colors.white;
  static const grey = Color(0xFF6B6B6B);
  static const inputFill = Color(0xFFF7F7F7);
  static const darkSurface = Color(0xFF121212);
}

final TextStyle fascinate = GoogleFonts.fascinate(
  fontWeight: FontWeight.w400,
  fontStyle: FontStyle.normal,
);

final TextStyle spicyRice = GoogleFonts.spicyRice(
  fontWeight: FontWeight.w400,
  fontStyle: FontStyle.normal,
);

final TextStyle kavoon = GoogleFonts.kavoon(
  fontWeight: FontWeight.w400,
  fontStyle: FontStyle.normal,
);

TextStyle oswald({double fontSize = 16, FontWeight fontWeight = FontWeight.w400, Color color = AppColors.black}) {
  return GoogleFonts.oswald(
    fontSize: fontSize,
    fontWeight: fontWeight,
    fontStyle: FontStyle.normal,
    color: color,
  );
}

ThemeData buildAppTheme({bool isDark = false}) {
  final base = isDark ? ThemeData.dark(useMaterial3: true) : ThemeData.light(useMaterial3: true);
  final scaffoldBg = isDark ? AppColors.darkSurface : AppColors.white;
  final cardBg = isDark ? AppColors.black : AppColors.white;
  final textColor = isDark ? AppColors.white : AppColors.black;

  return base.copyWith(
    scaffoldBackgroundColor: scaffoldBg,
    colorScheme: base.colorScheme.copyWith(
      primary: AppColors.yellow,
      secondary: AppColors.black,
      surface: scaffoldBg,
    ),
    textTheme: GoogleFonts.oswaldTextTheme(base.textTheme).copyWith(
      displayLarge: fascinate.copyWith(fontSize: 32, color: textColor),
      displayMedium: fascinate.copyWith(fontSize: 28, color: textColor),
      displaySmall: fascinate.copyWith(fontSize: 24, color: textColor),
      headlineLarge: oswald(fontSize: 22, fontWeight: FontWeight.w600, color: textColor),
      headlineMedium: oswald(fontSize: 20, fontWeight: FontWeight.w600, color: textColor),
      headlineSmall: oswald(fontSize: 18, fontWeight: FontWeight.w600, color: textColor),
      titleLarge: oswald(fontSize: 18, fontWeight: FontWeight.w500, color: textColor),
      titleMedium: oswald(fontSize: 16, fontWeight: FontWeight.w500, color: textColor),
      titleSmall: oswald(fontSize: 14, fontWeight: FontWeight.w500, color: textColor),
      bodyLarge: oswald(fontSize: 16, fontWeight: FontWeight.w400, color: textColor),
      bodyMedium: oswald(fontSize: 14, fontWeight: FontWeight.w400, color: textColor),
      bodySmall: oswald(fontSize: 12, fontWeight: FontWeight.w400, color: textColor),
      labelLarge: oswald(fontSize: 14, fontWeight: FontWeight.w500, color: textColor),
      labelMedium: oswald(fontSize: 12, fontWeight: FontWeight.w500, color: textColor),
      labelSmall: oswald(fontSize: 10, fontWeight: FontWeight.w400, color: textColor),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scaffoldBg,
      foregroundColor: textColor,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: fascinate.copyWith(fontSize: 20, color: textColor),
    ),
    cardColor: cardBg,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? AppColors.black : AppColors.inputFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.yellow, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent, width: 2),
      ),
      labelStyle: oswald(fontSize: 14, fontWeight: FontWeight.w500, color: textColor),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.yellow,
        foregroundColor: AppColors.black,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: oswald(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.black),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.black),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.black,
      contentTextStyle: const TextStyle(color: AppColors.yellow),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

/// Reusable branded button (yellow fill or black fill).
class BrandButton extends StatelessWidget {
  const BrandButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.inverted = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool inverted; // true = black bg, yellow text
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final bg = inverted ? AppColors.black : AppColors.yellow;
    final fg = inverted ? AppColors.yellow : AppColors.black;

    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg.withValues(alpha: 0.6),
          disabledForegroundColor: fg.withValues(alpha: 0.7),
        ),
        onPressed: loading && onPressed != null ? null : onPressed,
        child: loading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(fg),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20, color: fg),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: oswald(fontSize: 16, fontWeight: FontWeight.w600, color: fg),
                  ),
                ],
              ),
      ),
    );
  }
}
