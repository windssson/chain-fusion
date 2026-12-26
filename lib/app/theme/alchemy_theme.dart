import 'package:material_ui/material_ui.dart';

/// Dark Fantasy / Alchemy visual design tokens for Chain Fusion.
class AlchemyTheme {
  AlchemyTheme._();

  static const Color obsidianBg = Color(0xFF0E0D12);
  static const Color stoneCard = Color(0xFF1A1822);
  static const Color stoneBorder = Color(0xFF2D283B);
  static const Color alchemyGold = Color(0xFFF59E0B);
  static const Color mysticPurple = Color(0xFF9333EA);
  static const Color emberRed = Color(0xFFDC2626);
  static const Color venomEmerald = Color(0xFF10B981);
  static const Color parchmentText = Color(0xFFF3EFE6);
  static const Color mutedAsh = Color(0xFF9B95A8);

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      surface: stoneCard,
      primary: alchemyGold,
      onPrimary: Colors.black,
      secondary: mysticPurple,
      onSecondary: Colors.white,
      error: emberRed,
      onSurface: parchmentText,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: obsidianBg,
      colorScheme: scheme,
      cardTheme: CardThemeData(
        color: stoneCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: stoneBorder),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: obsidianBg,
        foregroundColor: parchmentText,
        elevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: alchemyGold,
          foregroundColor: Colors.black,
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
    );
  }
}
