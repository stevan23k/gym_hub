import 'package:flutter_test/flutter_test.dart';
import 'package:gym_hub/services/exercise_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
