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
    required this.nameDe,
    required this.bodyPart,
    required this.category,
    required this.difficulty,
    required this.normalizedNameEs,
    required this.normalizedNameEn,
    required this.normalizedNameDe,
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
    final nameDe = json['name_de'] as String;
    final muscles = [
      ...(json['primary_muscles'] as List? ?? const []),
      ...(json['secondary_muscles'] as List? ?? const []),
    ].map((muscle) => Muscle.fromJson(muscle).labels.searchText).join(' ');
    final tags = (json['tags'] as List? ?? const []).join(' ');

    return ExerciseSummary(
      id: json['id'] as String,
      nameEs: nameEs,
      nameEn: nameEn,
      nameDe: nameDe,
      bodyPart: bodyPart,
      category: category,
      difficulty: difficulty,
      equipment: equipment,
      imageAsset: images.startAsset ?? images.peakAsset ?? images.mainAsset,
      normalizedNameEs: normalizeExerciseText(nameEs),
      normalizedNameEn: normalizeExerciseText(nameEn),
      normalizedNameDe: normalizeExerciseText(nameDe),
      searchText: normalizeExerciseText(
        [
          nameEs,
          nameEn,
          nameDe,
          bodyPart.labels.searchText,
          category.labels.searchText,
          difficulty.labels.searchText,
          equipment?.labels.searchText ?? '',
          muscles,
          tags,
        ].join(' '),
      ),
    );
  }

  final String id;
  final String nameEs;
  final String nameEn;
  final String nameDe;
  final String normalizedNameDe;
  String nameFor(String code) => switch (code) {
    'en' => nameEn,
    'de' => nameDe,
    _ => nameEs,
  };
  final BodyPart bodyPart;
  final ExerciseCategory category;
  final Difficulty difficulty;
  final Equipment? equipment;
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
