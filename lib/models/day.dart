class RoutineExercise {
  const RoutineExercise({
    required this.name,
    required this.series,
    required this.reps,
    this.durationSeconds,
    this.image,
    this.id = '',
  });

  factory RoutineExercise.fromJson(Map<String, dynamic> json) {
    final name = json['name'] as String;
    final series = (json['series'] as num).toInt();
    final reps = (json['reps'] as num?)?.toInt() ?? 0;
    final rawDuration = (json['durationSeconds'] as num?)?.toInt();
    final durationSeconds = rawDuration != null && rawDuration > 0
        ? rawDuration
        : null;
    return RoutineExercise(
      id: json['id'] as String? ?? idFrom(name, series, reps, durationSeconds),
      name: name,
      series: series,
      reps: reps,
      durationSeconds: durationSeconds,
      image: json['image'] as String?,
    );
  }

  /// Identificador estable para documentos antiguos que aún no tenían id.
  ///
  /// Los ejercicios por tiempo agregan la duración al identificador para no
  /// chocar con el historial de una variante con repeticiones.
  static String idFrom(
    String name,
    int series,
    int reps, [
    int? durationSeconds,
  ]) {
    final base = '${name.trim().toLowerCase()}|$series|$reps';
    return durationSeconds == null || durationSeconds <= 0
        ? base
        : '$base|${durationSeconds}s';
  }

  /// Identificador del ejercicio, usado como clave en el historial.
  final String id;
  final String name;
  final int series;
  final int reps;

  /// Duración de cada serie en segundos. Es `null` en ejercicios por
  /// repeticiones.
  final int? durationSeconds;
  final String? image;

  bool get isTimed => durationSeconds != null && durationSeconds! > 0;

  String get storageId =>
      id.isEmpty ? idFrom(name, series, reps, durationSeconds) : id;

  Map<String, dynamic> toJson() => {
    'id': storageId,
    'name': name,
    'series': series,
    'reps': reps,
    if (durationSeconds != null) 'durationSeconds': durationSeconds,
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

  DayRoutine moveExercise(int from, int to, List<String> expectedOrder) {
    // Evita mover otro ejercicio si la rutina cambió durante el arrastre.
    if (exercises.length != expectedOrder.length ||
        exercises.asMap().entries.any(
          (entry) => entry.value.storageId != expectedOrder[entry.key],
        )) {
      throw StateError('Routine changed during reorder');
    }
    final ordered = [...exercises];
    ordered.insert(to, ordered.removeAt(from));
    return copyWith(exercises: ordered);
  }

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
