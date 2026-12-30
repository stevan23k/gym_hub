import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:gym_hub/models/exercise.dart';
import 'package:gym_hub/models/exercise_filters.dart';
import 'package:gym_hub/models/exercise_summary.dart';

/// Catálogo de ejercicios con carga diferida.
///
/// Al iniciar se indexa el asset una sola vez en un isolate: solo se guardan
/// los campos necesarios para listar y buscar ([ExerciseSummary]). El detalle
/// completo de cada ejercicio se decodifica recién al abrir su vista previa.
class ExerciseService {
  static const String _asset = 'assets/exercises.json';

  static String? _raw;
  static Map<String, ExerciseSummary> _byName = const {};
  static List<ExerciseSummary>? _indice;
  static Map<String, _RangoEjercicio> _rangos = const {};
  static final Map<String, Exercise> _detalles = {};
  static Future<void>? _carga;

  /// Ejercicios indexados (livianos). Vacío hasta llamar a [load].
  static List<ExerciseSummary> get all => _indice ?? const [];

  static bool get cargado => _indice != null;

  /// Carga e indexa el catálogo una sola vez.
  static Future<void> load() {
    if (_indice != null) return Future.value();
    return _carga ??= _cargarConReintento();
  }

  static Future<void> _cargarConReintento() async {
    try {
      await _cargar();
    } catch (_) {
      _carga = null;
      rethrow;
    }
  }

  static Future<void> _cargar() async {
    final raw = await rootBundle.loadString(_asset);
    final indexado = await compute(_indexarEjercicios, raw);

    _raw = raw;
    _indice = List<ExerciseSummary>.of(indexado.resumenes)
      ..sort((a, b) => a.normalizedNameEs.compareTo(b.normalizedNameEs));
    // Las rutinas existentes usan el nombre en español como clave.
    _byName = {
      for (final item in all) item.normalizedNameDe.trim(): item,
      for (final item in all) item.normalizedNameEn.trim(): item,
      for (final item in all) item.normalizedNameEs.trim(): item,
    };
    _rangos = {for (final rango in indexado.rangos) rango.id: rango};
  }

  /// Detalle completo de un ejercicio, decodificado bajo demanda y cacheado.
  static Future<Exercise> details(ExerciseSummary summary) async {
    final cacheado = _detalles[summary.id];
    if (cacheado != null) return cacheado;

    await load();

    final rango = _rangos[summary.id];
    final raw = _raw;
    if (rango == null || raw == null) {
      throw StateError('No se encontró el ejercicio ${summary.id}');
    }

    final json = jsonDecode(raw.substring(rango.inicio, rango.fin));
    final exercise = Exercise.fromJson(json as Map<String, dynamic>);
    _detalles[summary.id] = exercise;
    return exercise;
  }

  /// Busca por nombre (español, inglés o alemán), parte del cuerpo, músculos, equipo,
  /// categoría, dificultad y etiquetas. Los nombres que coinciden al inicio
  /// aparecen primero.
  static List<ExerciseSummary> search(
    String query, {
    ExerciseFilters? filters,
  }) {
    final normalized = normalizeExerciseText(query).trim();
    final filtered = filters != null && filters.count > 0;
    if (normalized.isEmpty && !filtered) return all;
    final candidates = filtered ? all.where(filters.matches) : all;
    if (normalized.isEmpty) return candidates.toList();

    final tokens = normalized.split(RegExp(r'\s+'));
    final matches = <_ScoredExercise>[];

    for (final exercise in candidates) {
      if (!tokens.every((token) => exercise.searchText.contains(token))) {
        continue;
      }
      matches.add(
        _ScoredExercise(
          exercise,
          _score(
            exercise.normalizedNameEs,
            exercise.normalizedNameEn,
            exercise.normalizedNameDe,
            normalized,
          ),
        ),
      );
    }

    matches.sort((a, b) {
      final byScore = a.score.compareTo(b.score);
      if (byScore != 0) return byScore;
      return a.exercise.normalizedNameEs.compareTo(b.exercise.normalizedNameEs);
    });

    return matches.map((match) => match.exercise).toList();
  }

  static String displayName(String name, String code) =>
      code == 'es' ? name : findByName(name)?.nameFor(code) ?? name;

  /// Devuelve el ejercicio cuyo nombre coincide exactamente con
  /// [name], ignorando acentos y mayúsculas.
  static ExerciseSummary? findByName(String name) {
    final normalized = normalizeExerciseText(name).trim();
    if (normalized.isEmpty) return null;
    return _byName[normalized];
  }

  static int _score(String nameEs, String nameEn, String nameDe, String query) {
    final names = [nameEs, nameEn, nameDe];
    if (names.contains(query)) return 0;
    if (names.any((name) => name.startsWith(query))) return 1;
    if (names.any((name) => name.contains(query))) return 2;
    return 3;
  }
}

// -----------------------------------------------------------------------------
// Indexado en un isolate
// -----------------------------------------------------------------------------

_ExerciseIndex _indexarEjercicios(String raw) {
  final objetos = _extraerRangos(raw);
  final resumenes = <ExerciseSummary>[];
  final rangos = <_RangoEjercicio>[];

  for (final objeto in objetos) {
    final json = jsonDecode(raw.substring(objeto.inicio, objeto.fin));
    final resumen = ExerciseSummary.fromJson(json as Map<String, dynamic>);
    resumenes.add(resumen);
    rangos.add(_RangoEjercicio(resumen.id, objeto.inicio, objeto.fin));
  }

  return _ExerciseIndex(resumenes, rangos);
}

/// Encuentra los límites de cada objeto dentro del array `"exercises"` sin
/// decodificar todo el JSON de una vez.
List<_ObjetoJson> _extraerRangos(String raw) {
  final clave = raw.indexOf('"exercises"');
  if (clave < 0) {
    throw const FormatException('El catálogo no tiene el campo "exercises"');
  }
  final inicioArray = raw.indexOf('[', clave);
  if (inicioArray < 0) {
    throw const FormatException('El campo "exercises" no es un array');
  }

  final objetos = <_ObjetoJson>[];
  var profundidad = 0;
  var enString = false;
  var escapado = false;
  int? inicio;

  for (var i = inicioArray + 1; i < raw.length; i++) {
    final codigo = raw.codeUnitAt(i);

    if (enString) {
      if (escapado) {
        escapado = false;
      } else if (codigo == 0x5C) {
        escapado = true;
      } else if (codigo == 0x22) {
        enString = false;
      }
      continue;
    }

    if (codigo == 0x22) {
      enString = true;
    } else if (codigo == 0x7B) {
      if (profundidad == 0) inicio = i;
      profundidad++;
    } else if (codigo == 0x7D) {
      profundidad--;
      if (profundidad == 0 && inicio != null) {
        objetos.add(_ObjetoJson(inicio, i + 1));
        inicio = null;
      }
    } else if (codigo == 0x5D && profundidad == 0) {
      break;
    }
  }

  return objetos;
}

class _ExerciseIndex {
  const _ExerciseIndex(this.resumenes, this.rangos);

  final List<ExerciseSummary> resumenes;
  final List<_RangoEjercicio> rangos;
}

class _ObjetoJson {
  const _ObjetoJson(this.inicio, this.fin);

  final int inicio;
  final int fin;
}

class _RangoEjercicio {
  const _RangoEjercicio(this.id, this.inicio, this.fin);

  final String id;
  final int inicio;
  final int fin;
}

class _ScoredExercise {
  const _ScoredExercise(this.exercise, this.score);

  final ExerciseSummary exercise;
  final int score;
}
