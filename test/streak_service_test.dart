import 'package:flutter_test/flutter_test.dart';
import 'package:gym_hub/services/streak_service.dart';

void main() {
  group('StreakService.calcular', () {
    test('cuenta días consecutivos entrenados', () {
      final racha = StreakService.calcular(
        {'2026-12-27', '2026-12-28', '2026-12-29'},
        ahora: DateTime(2026, 12, 29), // martes
      );
      expect(racha, 3);
    });

    test('no rompe la racha si un día intermedio es de descanso', () {
      // Lun entrenado, Mar descanso, Mié entrenado, Jue entrenado (hoy)
      final racha = StreakService.calcular(
        {
          '2026-12-28', // lunes
          '2026-12-30', // miércoles
          '2026-12-31', // jueves
        },
        ahora: DateTime(2026, 12, 31),
        diasDescanso: {'Martes'},
      );
      expect(racha, 3);
    });

    test(
      'si hoy no se entrenó pero es descanso, mantiene la racha anterior',
      () {
        // Mié entrenado, Jue descanso (hoy)
        final racha = StreakService.calcular(
          {'2026-12-30'}, // miércoles
          ahora: DateTime(2026, 12, 31), // jueves
          diasDescanso: {'Jueves'},
        );
        expect(racha, 1);
      },
    );

    test('un día sin entrenar y sin descanso sí rompe la racha', () {
      // Lun entrenado, Mar faltó, Mié entrenado (hoy)
      final racha = StreakService.calcular({
        '2026-12-28', // lunes
        '2026-12-30', // miércoles
      }, ahora: DateTime(2026, 12, 30));
      expect(racha, 1);
    });
  });
}
