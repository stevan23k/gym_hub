import 'package:flutter_test/flutter_test.dart';
import 'package:gym_hub/services/exercise_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('la búsqueda multilingüe conserva el nombre de la rutina', () async {
    await ExerciseService.load();
    final row = ExerciseService.findByName('Rueda Abdominal')!;
    expect(ExerciseService.search('Bauchroller').first.id, row.id);
    expect(ExerciseService.search('Ab Wheel Rollout').first.id, row.id);
    expect(ExerciseService.displayName(row.nameEs, 'de'), 'Bauchroller');
    expect(ExerciseService.displayName('Mi rutina', 'en'), 'Mi rutina');
    final detail = await ExerciseService.details(row);
    expect(detail.instructionsFor('de'), detail.instructionsDe);
    expect(detail.tipsFor('en'), detail.tipsEn);
    expect(row.nameEs, 'Rueda Abdominal');
  });

  test('indexa el catálogo, busca y carga detalles bajo demanda', () async {
    await ExerciseService.load();

    expect(ExerciseService.cargado, isTrue);
    expect(ExerciseService.all, isNotEmpty);

    final resultados = ExerciseService.search('sentadilla');
    expect(resultados, isNotEmpty);

    final resumen = resultados.first;
    expect(resumen.nameEs, isNotEmpty);
    expect(resumen.searchText, contains('sentadilla'));

    final detalle = await ExerciseService.details(resumen);
    expect(detalle.id, resumen.id);
    expect(detalle.nameEs, resumen.nameEs);

    final porNombre = ExerciseService.findByName(resumen.nameEs);
    expect(porNombre?.id, resumen.id);
    expect(ExerciseService.findByName('Ejercicio inventado de prueba'), isNull);
  });
}
