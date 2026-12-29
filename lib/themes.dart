import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opciones de aspecto disponibles en la app.
enum AppThemeOption {
  light,
  dark,
  ocean,
  forest,
  sunset,
  lavender,
  discord,
  rose,
  love,
  mint;

  String get label => switch (this) {
    AppThemeOption.light => 'Claro',
    AppThemeOption.dark => 'Oscuro',
    AppThemeOption.ocean => 'Océano',
    AppThemeOption.forest => 'Bosque',
    AppThemeOption.sunset => 'Atardecer',
    AppThemeOption.lavender => 'Lavanda',
    AppThemeOption.discord => 'Discord',
    AppThemeOption.rose => 'Rose',
    AppThemeOption.love => 'Love',
    AppThemeOption.mint => 'Menta',
  };

  String get description => switch (this) {
    AppThemeOption.light => 'Índigo, fucsia y turquesa sobre fondos claros.',
    AppThemeOption.dark => 'Índigo, rosa y cian con superficies profundas.',
    AppThemeOption.ocean => 'Turquesa, azul y ámbar con aire fresco.',
    AppThemeOption.forest => 'Verde bosque, azul cielo y dorado natural.',
    AppThemeOption.sunset =>
      'Naranja, rosa y violeta con calidez de atardecer.',
    AppThemeOption.lavender => 'Violeta, azul y rosa en tonos suaves.',
    AppThemeOption.discord => 'Tema inspirado en los colores de Discord.',
    AppThemeOption.rose => 'Paleta de color rosa, agradable.',
    AppThemeOption.love =>
      'El amor es como una rosa: hermoso, pero a la vez frágil.',
    AppThemeOption.mint => 'Menta, aguamarina y lima con aire fresco.',
  };
}

class AppThemes {
  static final love = _buildTriad(
    brightness: Brightness.light,
    primarySeed: const Color(0xFF892325),
    secondarySeed: const Color(0xFFF10222),
    tertiarySeed: const Color(0xFFFFF9F2),
  );

  static final rose = _buildTriad(
    brightness: Brightness.dark,
    primarySeed: const Color(0xFF6D0008),
    secondarySeed: const Color(0xFF045C7A),
    tertiarySeed: const Color(0xFFF2CED8),
  );
  static final light = _buildTriad(
    brightness: Brightness.light,
    primarySeed: const Color(0xFF4F46E5),
    secondarySeed: const Color(0xFFD81B60),
    tertiarySeed: const Color(0xFF0F9B8E),
  );

  static final dark = _buildTriad(
    brightness: Brightness.dark,
    primarySeed: const Color(0xFF6366F1),
    secondarySeed: const Color(0xFFEC407A),
    tertiarySeed: const Color(0xFF26C6DA),
  );

  static final ocean = _buildTriad(
    brightness: Brightness.light,
    primarySeed: const Color(0xFF00838F),
    secondarySeed: const Color(0xFF1E88E5),
    tertiarySeed: const Color(0xFFF59E0B),
  );

  static final forest = _buildTriad(
    brightness: Brightness.light,
    primarySeed: const Color(0xFF2E7D32),
    secondarySeed: const Color(0xFF0288D1),
    tertiarySeed: const Color(0xFFB7791F),
  );

  static final sunset = _buildTriad(
    brightness: Brightness.light,
    primarySeed: const Color(0xFFEF6C00),
    secondarySeed: const Color(0xFFD81B60),
    tertiarySeed: const Color(0xFF7B1FA2),
  );

  static final lavender = _buildTriad(
    brightness: Brightness.light,
    primarySeed: const Color(0xFF6A1B9A),
    secondarySeed: const Color(0xFF3949AB),
    tertiarySeed: const Color(0xFFD81B60),
  );

  static final ThemeData discord = _buildTriad(
    brightness: Brightness.dark,
    primarySeed: const Color(0xFF7289da),
    secondarySeed: const Color(0xFF424549),
    tertiarySeed: const Color(0xFF1e2124),
  );

  static final mint = _buildTriad(
    brightness: Brightness.light,
    primarySeed: const Color(0xFF00897B),
    secondarySeed: const Color(0xFF26A69A),
    tertiarySeed: const Color(0xFF7CB342),
  );

  static ThemeData of(AppThemeOption option) => switch (option) {
    AppThemeOption.light => light,
    AppThemeOption.dark => dark,
    AppThemeOption.ocean => ocean,
    AppThemeOption.forest => forest,
    AppThemeOption.sunset => sunset,
    AppThemeOption.lavender => lavender,
    AppThemeOption.discord => discord,
    AppThemeOption.rose => rose,
    AppThemeOption.love => love,
    AppThemeOption.mint => mint,
  };

  /// Combina tres paletas derivadas de semillas distintas para ampliar la
  /// variedad de acentos sin perder la armonía del conjunto.
  static ThemeData _buildTriad({
    required Brightness brightness,
    required Color primarySeed,
    required Color secondarySeed,
    required Color tertiarySeed,
  }) {
    final primaryScheme = ColorScheme.fromSeed(
      seedColor: primarySeed,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    final secondaryScheme = ColorScheme.fromSeed(
      seedColor: secondarySeed,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    final tertiaryScheme = ColorScheme.fromSeed(
      seedColor: tertiarySeed,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );

    final scheme = primaryScheme.copyWith(
      secondary: secondaryScheme.primary,
      onSecondary: secondaryScheme.onPrimary,
      secondaryContainer: secondaryScheme.primaryContainer,
      onSecondaryContainer: secondaryScheme.onPrimaryContainer,
      secondaryFixed: secondaryScheme.primaryFixed,
      secondaryFixedDim: secondaryScheme.primaryFixedDim,
      onSecondaryFixed: secondaryScheme.onPrimaryFixed,
      onSecondaryFixedVariant: secondaryScheme.onPrimaryFixedVariant,
      tertiary: tertiaryScheme.primary,
      onTertiary: tertiaryScheme.onPrimary,
      tertiaryContainer: tertiaryScheme.primaryContainer,
      onTertiaryContainer: tertiaryScheme.onPrimaryContainer,
      tertiaryFixed: tertiaryScheme.primaryFixed,
      tertiaryFixedDim: tertiaryScheme.primaryFixedDim,
      onTertiaryFixed: tertiaryScheme.onPrimaryFixed,
      onTertiaryFixedVariant: tertiaryScheme.onPrimaryFixedVariant,
    );

    return _buildTheme(scheme);
  }

  static ThemeData _buildTheme(ColorScheme scheme) {
    final base = ThemeData.from(colorScheme: scheme, useMaterial3: true);
    final textTheme = base.textTheme;
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(30),
    );

    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarThemeData(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: scheme.onPrimary),
        actionsIconTheme: IconThemeData(color: scheme.onPrimary),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.onPrimary,
          fontWeight: FontWeight.bold,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: TextStyle(color: scheme.onInverseSurface),
        actionTextColor: scheme.inversePrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.onSurface.withValues(alpha: 0.12),
          disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.38),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: rounded,
          textStyle: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: rounded,
          textStyle: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.outline),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: rounded,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          shape: rounded,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.primary;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStatePropertyAll(scheme.onPrimary),
        side: BorderSide(color: scheme.outline, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.onPrimary;
          }
          return scheme.outline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.primary;
          }
          return scheme.surfaceContainerHighest;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.primary;
          }
          return scheme.outline;
        }),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.primaryContainer,
        circularTrackColor: scheme.surfaceContainerHighest,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: scheme.surface,
        selectedItemColor: scheme.primary,
        unselectedItemColor: scheme.onSurfaceVariant,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        iconColor: scheme.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: textTheme.headlineSmall?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.bold,
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.primary,
        textColor: scheme.onSurface,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.secondaryContainer,
        selectedColor: scheme.tertiaryContainer,
        labelStyle: TextStyle(color: scheme.onSecondaryContainer),
        secondaryLabelStyle: TextStyle(color: scheme.onTertiaryContainer),
        checkmarkColor: scheme.onTertiaryContainer,
        deleteIconColor: scheme.onSecondaryContainer,
        side: BorderSide(color: scheme.secondary.withValues(alpha: 0.3)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      iconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: TextStyle(color: scheme.onInverseSurface),
      ),
    );
  }
}

/// Estado global del tema. [MaterialApp] escucha este notifier y se reconstruye
/// cuando el usuario elige otro aspecto.
class ThemeController extends ValueNotifier<AppThemeOption> {
  ThemeController._() : super(AppThemeOption.light);

  static final ThemeController instance = ThemeController._();
  static const String _preferenceKey = 'app_theme';

  ThemeData get theme => AppThemes.of(value);

  /// Restaura el tema guardado. Si no hay preferencia o falla la lectura, se
  /// mantiene el tema claro por defecto.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(_preferenceKey);
      if (stored == null) return;

      for (final option in AppThemeOption.values) {
        if (option.name == stored) {
          value = option;
          return;
        }
      }
    } catch (_) {
      // Sin almacenamiento disponible se usa el tema por defecto.
    }
  }

  void select(AppThemeOption option) {
    if (value == option) return;
    value = option;
    unawaited(_save(option));
  }

  Future<void> _save(AppThemeOption option) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_preferenceKey, option.name);
    } catch (_) {
      // El cambio sigue funcionando durante la sesión aunque no se persista.
    }
  }
}

final ThemeController themeController = ThemeController.instance;
