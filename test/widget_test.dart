import 'package:flutter_test/flutter_test.dart';
import 'package:gym_hub/models/exercise_summary.dart';
import 'package:gym_hub/ruta/app_tabs.dart';
import 'package:gym_hub/ruta/rutas.dart';

void main() {
  group('Rutas', () {
    test('las pestañas principales tienen rutas únicas', () {
      final paths = AppTab.values.map((tab) => tab.path).toSet();
      expect(paths, hasLength(AppTab.values.length));
      expect(paths, contains(Rutas.inicio));
      expect(paths, contains(Rutas.calendario));
      expect(paths, contains(Rutas.configuracion));
    });

    test('arma rutas hijas a partir del día', () {
      expect(Rutas.dia('Lunes'), '/home/day/Lunes');
      expect(
        Rutas.agregarEjercicio('Miércoles'),
        '/home/day/Mi%C3%A9rcoles/add',
      );
      expect(Rutas.editarEjercicio('Domingo', 2), '/home/day/Domingo/edit/2');
    });

    test('la pantalla de aspecto cuelga de settings', () {
      expect(Rutas.apariencia, '/settings/appearance');
    });
  });

  test('normaliza nombres para búsquedas sin acentos', () {
    expect(normalizeExerciseText('Sentadilla Búlgara'), 'sentadilla bulgara');
    expect(normalizeExerciseText('Press de Banca'), 'press de banca');
  });
}
