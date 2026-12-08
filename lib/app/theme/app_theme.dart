import 'package:flutter/material.dart';

/// Semantic colors and typography helpers for dense financial UI.
@immutable
class TradingColors extends ThemeExtension<TradingColors> {
  const TradingColors({
    required this.gain,
    required this.loss,
    required this.gainSurface,
    required this.lossSurface,
    required this.neutralSurface,
  });

  final Color gain;
  final Color loss;
  final Color gainSurface;
  final Color lossSurface;
  final Color neutralSurface;

  static const light = TradingColors(
    gain: Color(0xFF0B875B),
    loss: Color(0xFFD92D20),
    gainSurface: Color(0x260B875B),
    lossSurface: Color(0x26D92D20),
    neutralSurface: Color(0x1464748B),
  );

  static const dark = TradingColors(
    gain: Color(0xFF22C55E),
    loss: Color(0xFFEF4444),
    gainSurface: Color(0x3322C55E),
    lossSurface: Color(0x38EF4444),
    neutralSurface: Color(0x2494A3B8),
  );

  @override
  TradingColors copyWith({
    Color? gain,
    Color? loss,
    Color? gainSurface,
    Color? lossSurface,
    Color? neutralSurface,
  }) {
    return TradingColors(
      gain: gain ?? this.gain,
      loss: loss ?? this.loss,
      gainSurface: gainSurface ?? this.gainSurface,
      lossSurface: lossSurface ?? this.lossSurface,
      neutralSurface: neutralSurface ?? this.neutralSurface,
    );
  }

  @override
  TradingColors lerp(covariant ThemeExtension<TradingColors>? other, double t) {
    if (other is! TradingColors) return this;
    return TradingColors(
      gain: Color.lerp(gain, other.gain, t) ?? gain,
      loss: Color.lerp(loss, other.loss, t) ?? loss,
      gainSurface: Color.lerp(gainSurface, other.gainSurface, t) ?? gainSurface,
      lossSurface: Color.lerp(lossSurface, other.lossSurface, t) ?? lossSurface,
      neutralSurface:
          Color.lerp(neutralSurface, other.neutralSurface, t) ?? neutralSurface,
    );
  }

  static TradingColors of(BuildContext context) {
    return Theme.of(context).extension<TradingColors>() ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }
}

abstract final class AppTheme {
  static const TextStyle tabularNumberStyle = TextStyle(
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const Color _crimson = Color(0xFFEF4444);
  static const Color _deepCrimson = Color(0xFFDC2626);

  static ThemeData get lightTheme {
    final scheme = ColorScheme.fromSeed(
      seedColor: _deepCrimson,
      brightness: Brightness.light,
    ).copyWith(
      primary: _deepCrimson,
      secondary: _crimson,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      visualDensity: VisualDensity.compact,
      scaffoldBackgroundColor: const Color(0xFFFAFAFA),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        color: Colors.white,
      ),
      dividerTheme: DividerThemeData(
        space: 1,
        thickness: 0.6,
        color: scheme.outlineVariant.withValues(alpha: 0.5),
      ),
      extensions: const [TradingColors.light],
    );
  }

  /// Primary Red & Black trading theme.
  static ThemeData get darkTheme {
    const bgBlack = Color(0xFF09090B);
    const surfaceBlack = Color(0xFF111115);
    const cardBlack = Color(0xFF16161C);
    const elevatedBlack = Color(0xFF1F1F27);
    const borderDark = Color(0xFF2A2A34);

    const scheme = ColorScheme.dark(
      primary: _crimson,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFF7F1D1D),
      onPrimaryContainer: Color(0xFFFEE2E2),
      secondary: Color(0xFFF87171),
      onSecondary: Colors.black,
      secondaryContainer: Color(0xFF3B1214),
      onSecondaryContainer: Color(0xFFFECACA),
      surface: surfaceBlack,
      onSurface: Color(0xFFF4F4F5),
      onSurfaceVariant: Color(0xFFA1A1AA),
      surfaceContainerLow: Color(0xFF121217),
      surfaceContainer: cardBlack,
      surfaceContainerHigh: elevatedBlack,
      surfaceContainerHighest: Color(0xFF262630),
      outline: Color(0xFF3F3F46),
      outlineVariant: borderDark,
      error: Color(0xFFF87171),
      onError: Colors.black,
      errorContainer: Color(0xFF7F1D1D),
      onErrorContainer: Color(0xFFFEE2E2),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      visualDensity: VisualDensity.compact,
      scaffoldBackgroundColor: bgBlack,
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0D0D11),
        foregroundColor: Color(0xFFF4F4F5),
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF0D0D11),
        indicatorColor: _crimson.withValues(alpha: 0.18),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: _crimson);
          }
          return const IconThemeData(color: Color(0xFFA1A1AA));
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: _crimson,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            );
          }
          return const TextStyle(
            color: Color(0xFFA1A1AA),
            fontSize: 12,
          );
        }),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: _deepCrimson,
        foregroundColor: Colors.white,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: borderDark),
        ),
        color: cardBlack,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardBlack,
        selectedColor: _crimson.withValues(alpha: 0.22),
        side: const BorderSide(color: borderDark),
        labelStyle: const TextStyle(color: Color(0xFFF4F4F5)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surfaceBlack,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardBlack,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderDark),
        ),
      ),
      dividerTheme: const DividerThemeData(
        space: 1,
        thickness: 0.7,
        color: borderDark,
      ),
      extensions: const [TradingColors.dark],
    );
  }
}
