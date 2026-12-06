import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_hub/themes.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

void _expectContrast(
  Color background,
  Color foreground,
  String label,
  AppThemeOption option,
) {
  expect(
    _contrast(background, foreground),
    greaterThanOrEqualTo(4.5),
    reason: 'Contraste insuficiente en $label para el tema ${option.name}.',
  );
}

void main() {
  test('cada tema combina tres acentos distintos', () {
    for (final option in AppThemeOption.values) {
      final scheme = AppThemes.of(option).colorScheme;
      expect(
        {scheme.primary, scheme.secondary, scheme.tertiary}.length,
        3,
        reason: 'El tema ${option.name} repite alguno de sus acentos.',
      );
    }
  });

  test('los temas tienen paletas distintas entre sí', () {
    final primaries = {
      for (final option in AppThemeOption.values)
        AppThemes.of(option).colorScheme.primary.toARGB32(),
    };
    expect(primaries.length, AppThemeOption.values.length);
  });

  test('todos los pares de color mantienen contraste legible', () {
    for (final option in AppThemeOption.values) {
      final scheme = AppThemes.of(option).colorScheme;
      _expectContrast(scheme.primary, scheme.onPrimary, 'primary', option);
      _expectContrast(
        scheme.secondary,
        scheme.onSecondary,
        'secondary',
        option,
      );
      _expectContrast(scheme.tertiary, scheme.onTertiary, 'tertiary', option);
      _expectContrast(scheme.surface, scheme.onSurface, 'surface', option);
      _expectContrast(
        scheme.surface,
        scheme.onSurfaceVariant,
        'onSurfaceVariant',
        option,
      );
      _expectContrast(
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
        'primaryContainer',
        option,
      );
      _expectContrast(
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
        'secondaryContainer',
        option,
      );
      _expectContrast(
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
        'tertiaryContainer',
        option,
      );
      _expectContrast(scheme.error, scheme.onError, 'error', option);
      _expectContrast(
        scheme.surface,
        scheme.error,
        'error sobre surface',
        option,
      );
    }
  });
}
