import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF1F7A6A);
  static const Color primaryDark = Color(0xFF14564A);
  static const Color primarySoft = Color(0xFFE7F5F2);
  static const Color accent = Color(0xFFE89B2C);
  static const Color surface = Color(0xFFF9FCFB);
  static const Color surfaceAlt = Color(0xFFFFFFFF);
  static const Color text = Color(0xFF1D2A2A);
  static const Color textMuted = Color(0xFF6B7C7C);
  static const Color border = Color(0xFFD7E5E2);
  static const Color danger = Color(0xFFD9534F);
  static const Color dangerSoft = Color(0xFFFBEAEA);
  static const Color warning = Color(0xFFE89B2C);
  static const Color warningSoft = Color(0xFFFDF3E2);
  static const Color success = Color(0xFF2E9B6B);
  static const Color successSoft = Color(0xFFEAF7F1);
  static const Color backgroundTop = Color(0xFFDFF3FF);
}

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.card,
    required this.surface,
    required this.text,
    required this.muted,
    required this.border,
    required this.primarySoft,
    required this.dangerSoft,
    required this.warningSoft,
    required this.successSoft,
    required this.scaffold,
    required this.inputFill,
    required this.overlay,
  });

  final Color card;
  final Color surface;
  final Color text;
  final Color muted;
  final Color border;
  final Color primarySoft;
  final Color dangerSoft;
  final Color warningSoft;
  final Color successSoft;
  final Color scaffold;
  final Color inputFill;
  final Color overlay;

  static const light = AppPalette(
    card: Colors.white,
    surface: AppColors.surface,
    text: AppColors.text,
    muted: AppColors.textMuted,
    border: AppColors.border,
    primarySoft: AppColors.primarySoft,
    dangerSoft: AppColors.dangerSoft,
    warningSoft: AppColors.warningSoft,
    successSoft: AppColors.successSoft,
    scaffold: AppColors.backgroundTop,
    inputFill: Colors.white,
    overlay: Colors.transparent,
  );

  static const dark = AppPalette(
    card: Color(0xFF142321),
    surface: Color(0xFF10201E),
    text: Color(0xFFEAF3F1),
    muted: Color(0xFF9AB0AC),
    border: Color(0xFF28423E),
    primarySoft: Color(0xFF153D36),
    dangerSoft: Color(0xFF3B2020),
    warningSoft: Color(0xFF3B2C17),
    successSoft: Color(0xFF17382A),
    scaffold: Color(0xFF081312),
    inputFill: Color(0xFF10201E),
    overlay: Color(0xE60A1514),
  );

  @override
  AppPalette copyWith({
    Color? card,
    Color? surface,
    Color? text,
    Color? muted,
    Color? border,
    Color? primarySoft,
    Color? dangerSoft,
    Color? warningSoft,
    Color? successSoft,
    Color? scaffold,
    Color? inputFill,
    Color? overlay,
  }) {
    return AppPalette(
      card: card ?? this.card,
      surface: surface ?? this.surface,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      border: border ?? this.border,
      primarySoft: primarySoft ?? this.primarySoft,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      warningSoft: warningSoft ?? this.warningSoft,
      successSoft: successSoft ?? this.successSoft,
      scaffold: scaffold ?? this.scaffold,
      inputFill: inputFill ?? this.inputFill,
      overlay: overlay ?? this.overlay,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      card: Color.lerp(card, other.card, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      border: Color.lerp(border, other.border, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      scaffold: Color.lerp(scaffold, other.scaffold, t)!,
      inputFill: Color.lerp(inputFill, other.inputFill, t)!,
      overlay: Color.lerp(overlay, other.overlay, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}

class AppTheme {
  static ThemeData get light => _build(Brightness.light, AppPalette.light);

  static ThemeData get dark => _build(Brightness.dark, AppPalette.dark);

  static ThemeData _build(Brightness brightness, AppPalette palette) {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: 'Cairo',
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: palette.surface,
        error: AppColors.danger,
        brightness: brightness,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: palette.scaffold,
      extensions: [palette],
      textTheme: base.textTheme.apply(bodyColor: palette.text, displayColor: palette.text),
      iconTheme: IconThemeData(color: palette.text),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: palette.text,
        titleTextStyle: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: palette.text,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: palette.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.card,
        titleTextStyle: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: palette.text,
        ),
        contentTextStyle: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 14,
          color: palette.text,
          height: 1.5,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.inputFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: TextStyle(
          color: palette.muted.withValues(alpha: 0.8),
          fontSize: 14,
          fontFamily: 'Cairo',
        ),
        labelStyle: TextStyle(
          color: palette.muted,
          fontSize: 14,
          fontFamily: 'Cairo',
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.4),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: brightness == Brightness.dark ? const Color(0xFF7EE0CC) : AppColors.primary,
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(color: brightness == Brightness.dark ? const Color(0xFF4DAE9D) : AppColors.primary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      listTileTheme: ListTileThemeData(
        textColor: palette.text,
        iconColor: palette.muted,
      ),
    );
  }
}
