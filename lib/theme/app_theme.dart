import 'package:flutter/material.dart';

/// Dark theme inspired by TickTick / HabitBull
class AppTheme {
  static const _bgDark = Color(0xFF1A1D21);
  static const _bgCard = Color(0xFF23262A);
  static const _bgElevated = Color(0xFF2C3036);
  static const _primaryGreen = Color(0xFF4CAF50);
  static const _primaryGreenDim = Color(0xFF388E3C);
  static const _textPrimary = Color(0xFFE8EAED);
  static const _textSecondary = Color(0xFF9AA0A6);
  static const _divider = Color(0xFF3C4043);

  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _bgDark,
        colorScheme: const ColorScheme.dark(
          primary: _primaryGreen,
          onPrimary: Colors.black87,
          primaryContainer: _primaryGreenDim,
          surface: _bgCard,
          onSurface: _textPrimary,
          onSurfaceVariant: _textSecondary,
          outline: _divider,
          error: Color(0xFFCF6679),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: _bgDark,
          foregroundColor: _textPrimary,
          elevation: 0,
          scrolledUnderElevation: 1,
        ),
        cardTheme: CardThemeData(
          color: _bgCard,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: _primaryGreen,
          foregroundColor: Colors.white,
        ),
        dividerColor: _divider,
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: _bgCard,
          modalBackgroundColor: _bgCard,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: _bgCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
}
