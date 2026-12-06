import 'package:flutter/material.dart';

class AppTheme {
  // Surface tokens from DESIGN.md
  static const Color surface0 = Color(0xFFF9F9F7); // Canvas nền ngoài
  static const Color surface1 = Color(0xFFFCFCFB); // Nền vùng trình bày / card
  static const Color surface2 = Color(0xFFFFFFFF); // Nền màn hình / card trắng

  // Text tokens
  static const Color textPrimary = Color(0xFF0B0B0B); // Văn bản chính
  static const Color textSecondary = Color(0xFF52514E); // Văn bản phụ
  static const Color textMuted = Color(0xFF6E6C66); // Gợi ý / nhãn phụ (>= 5.0:1 WCAG AA)

  // Accent tokens
  static const Color fillAccent = Color(0xFF2A78D6); // Nền accent / CTA chính
  static const Color onAccent = Color(0xFFFFFFFF); // Văn bản trên accent
  static const Color onAccentMuted = Color(0xE6FFFFFF); // 90% white trên nền accent (>= 4.6:1)
  static const Color textAccent = Color(0xFF184F95); // Văn bản accent
  static const Color bgAccent = Color(0xFFCDE2FB); // Nền accent nhạt / badge
  static const Color snackBarBg = Color(0xFF1E293B); // Nền thông báo nổi thống nhất

  // Border tokens
  static const Color borderStrong = Color(0x330B0B0B); // Viền rõ (~20% alpha)
  static const Color border = Color(0x1A0B0B0B); // Viền mỏng (~10% alpha)

  // Statuses
  static const Color bgSuccess = Color(0xFFCAEAC7);
  static const Color textSuccess = Color(0xFF006300);
  static const Color bgWarning = Color(0xFFF9DCA4);
  static const Color textWarning = Color(0xFF734500);
  static const Color bgDanger = Color(0xFFFAD6D6);
  static const Color textDanger = Color(0xFF8E2626);

  // Backward compatibility alias
  static const Color primaryColor = fillAccent;
  static const Color secondaryColor = textAccent;
  static const Color backgroundColor = surface1;
  static const Color surfaceColor = surface2;
  static const Color errorColor = textDanger;
  static const Color successColor = textSuccess;

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: surface2,
      fontFamily: 'Roboto',
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: fillAccent,
        onPrimary: onAccent,
        secondary: textAccent,
        onSecondary: onAccent,
        error: textDanger,
        onError: onAccent,
        surface: surface2,
        onSurface: textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surface2,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 48,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        iconTheme: IconThemeData(
          color: textSecondary,
          size: 21,
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: textAccent,
        unselectedLabelColor: textSecondary,
        indicatorColor: fillAccent,
        dividerColor: border,
        dividerHeight: 0.5,
        labelStyle: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w400),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: fillAccent,
          foregroundColor: onAccent,
          elevation: 0,
          minimumSize: const Size(double.infinity, 46),
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          minimumSize: const Size(double.infinity, 44),
          side: const BorderSide(color: borderStrong, width: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        hintStyle: const TextStyle(color: textMuted, fontSize: 13.5),
        labelStyle: const TextStyle(color: textSecondary, fontSize: 13.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: borderStrong, width: 0.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: borderStrong, width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: fillAccent, width: 1.0),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: textDanger, width: 0.8),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 0.5,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
        backgroundColor: snackBarBg,
        contentTextStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        elevation: 3,
      ),
    );
  }
}
