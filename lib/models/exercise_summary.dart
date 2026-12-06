import 'exercise.dart';
import 'exercise_enums.dart';

/// Versión liviana de un ejercicio para listar y buscar sin cargar en memoria
/// descripciones, instrucciones, consejos e imágenes completas.
///
/// El detalle completo se pide recién cuando el usuario abre la vista previa.
class ExerciseSummary {
  const ExerciseSummary({
    required this.id,
    required this.nameEs,
    required this.nameEn,
    required this.bodyPart,
    required this.category,
    required this.difficulty,
    required this.normalizedNameEs,
    required this.normalizedNameEn,
    required this.searchText,
    this.equipment,
    this.imageAsset,
  });

  factory ExerciseSummary.fromJson(Map<String, dynamic> json) {
    final bodyPart = BodyPart.fromJson(json['body_part']);
    final category = ExerciseCategory.fromJson(json['category']);
    final difficulty = Difficulty.fromJson(json['difficulty']);
    final equipment = json['equipment'] == null
        ? null
        : Equipment.fromJson(json['equipment']);
    final images = ExerciseImages.fromJson(
      json['images'] as Map<String, dynamic>? ?? const {},
    );
    final nameEs = json['name_es'] as String;
    final nameEn = json['name_en'] as String;
    final muscles = [
      ...(json['primary_muscles'] as List? ?? const []),
      ...(json['secondary_muscles'] as List? ?? const []),
    ].map((muscle) => Muscle.fromJson(muscle).label).join(' ');
    final tags = (json['tags'] as List? ?? const []).join(' ');

    return ExerciseSummary(
      id: json['id'] as String,
      nameEs: nameEs,
      nameEn: nameEn,
      bodyPart: bodyPart.label,
      category: category.label,
      difficulty: difficulty.label,
      equipment: equipment?.label,
      imageAsset: images.startAsset ?? images.peakAsset ?? images.mainAsset,
      normalizedNameEs: normalizeExerciseText(nameEs),
      normalizedNameEn: normalizeExerciseText(nameEn),
      searchText: normalizeExerciseText(
        [
          nameEs,
          nameEn,
          bodyPart.label,
          category.label,
          difficulty.label,
          equipment?.label ?? '',
          muscles,
          tags,
        ].join(' '),
      ),
    );
  }

  final String id;
  final String nameEs;
  final String nameEn;
  final String bodyPart;
  final String category;
  final String difficulty;
  final String? equipment;
  final String? imageAsset;
  final String normalizedNameEs;
  final String normalizedNameEn;
  final String searchText;
}

/// Normaliza texto para búsquedas: minúsculas y sin acentos.
String normalizeExerciseText(String value) {
  var result = value.toLowerCase();
  const equivalents = {
    'á': 'a',
    'à': 'a',
    'ä': 'a',
    'â': 'a',
    'é': 'e',
    'è': 'e',
    'ë': 'e',
    'ê': 'e',
    'í': 'i',
    'ì': 'i',
    'ï': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ö': 'o',
    'ô': 'o',
    'ú': 'u',
    'ù': 'u',
    'ü': 'u',
    'û': 'u',
    'ñ': 'n',
    'ç': 'c',
  };
  equivalents.forEach((from, to) => result = result.replaceAll(from, to));
  return result;
}
