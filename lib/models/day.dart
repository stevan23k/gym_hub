class RoutineExercise {
  const RoutineExercise({
    required this.name,
    required this.series,
    required this.reps,
    this.image,
    this.id = '',
  });

  factory RoutineExercise.fromJson(Map<String, dynamic> json) {
    final name = json['name'] as String;
    final series = (json['series'] as num).toInt();
    final reps = (json['reps'] as num).toInt();
    return RoutineExercise(
      id: json['id'] as String? ?? idFrom(name, series, reps),
      name: name,
      series: series,
      reps: reps,
      image: json['image'] as String?,
    );
  }

  /// Identificador estable para documentos antiguos que aún no tenían id.
  static String idFrom(String name, int series, int reps) =>
      '${name.trim().toLowerCase()}|$series|$reps';

  /// Identificador del ejercicio, usado como clave en el historial.
  final String id;
  final String name;
  final int series;
  final int reps;
  final String? image;

  String get storageId => id.isEmpty ? idFrom(name, series, reps) : id;

  Map<String, dynamic> toJson() => {
    'id': storageId,
    'name': name,
    'series': series,
    'reps': reps,
    if (image != null) 'image': image,
  };
}

class DayRoutine {
  DayRoutine({
    required this.name,
    this.isRestDay = false,
    List<RoutineExercise>? exercises,
  }) : exercises = List.of(exercises ?? const []);

  factory DayRoutine.fromJson(Map<String, dynamic> json) {
    return DayRoutine(
      name: json['name'] as String? ?? '',
      isRestDay: json['isRestDay'] == true || json['isRestDay'] == 1,
      exercises: (json['exercises'] as List? ?? const [])
          .map(
            (e) =>
                RoutineExercise.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
    );
  }

  final String name;
  final bool isRestDay;
  final List<RoutineExercise> exercises;

  DayRoutine copyWith({
    String? name,
    bool? isRestDay,
    List<RoutineExercise>? exercises,
  }) {
    return DayRoutine(
      name: name ?? this.name,
      isRestDay: isRestDay ?? this.isRestDay,
      exercises: exercises ?? this.exercises,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'isRestDay': isRestDay,
    'exercises': exercises.map((e) => e.toJson()).toList(),
  };
}
