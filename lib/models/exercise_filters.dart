import 'exercise_enums.dart';
import 'exercise_summary.dart';

/// Las opciones de cada grupo son alternativas. Los grupos se combinan.
class ExerciseFilters {
  ExerciseFilters();

  ExerciseFilters.copy(ExerciseFilters other) {
    parts.addAll(other.parts);
    muscles.addAll(other.muscles);
    equipment.addAll(other.equipment);
    goals.addAll(other.goals);
    categories.addAll(other.categories);
    difficulty.addAll(other.difficulty);
    primaryOnly = other.primaryOnly;
  }

  final parts = <BodyPart>{};
  final muscles = <Muscle>{};
  // El catálogo usa null para los ejercicios con peso corporal.
  final equipment = <Equipment?>{};
  final goals = <ExerciseGoal>{};
  final categories = <ExerciseCategory>{};
  final difficulty = <Difficulty>{};
  bool primaryOnly = false;

  int get count =>
      parts.length +
      muscles.length +
      equipment.length +
      goals.length +
      categories.length +
      difficulty.length;

  bool matches(ExerciseSummary item) =>
      (parts.isEmpty || parts.contains(item.bodyPart)) &&
      (equipment.isEmpty || equipment.contains(item.equipment)) &&
      (categories.isEmpty || categories.contains(item.category)) &&
      (difficulty.isEmpty || difficulty.contains(item.difficulty)) &&
      (goals.isEmpty || item.goals.any(goals.contains)) &&
      (muscles.isEmpty ||
          item.primaryMuscles.any(muscles.contains) ||
          (!primaryOnly && item.secondaryMuscles.any(muscles.contains)));
}
