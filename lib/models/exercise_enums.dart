T _parseEnum<T extends Enum>(
  List<T> values,
  String Function(T) valueOf,
  Object? json,
  String field,
) {
  if (json is! String) {
    throw FormatException('$field must be a string', json?.toString());
  }
  return values.firstWhere(
    (e) => valueOf(e) == json,
    orElse: () => throw FormatException('Unknown $field: $json'),
  );
}

enum ExerciseCategory {
  strength('strength'),
  cardio('cardio'),
  olympic('olympic'),
  plyometrics('plyometrics'),
  stretching('stretching');

  const ExerciseCategory(this.value);

  final String value;

  static ExerciseCategory fromJson(Object? json) =>
      _parseEnum(values, (e) => e.value, json, 'category');

  String toJson() => value;
}

enum ForceType {
  push('push'),
  pull('pull'),
  dynamic('dynamic'),
  static('static');

  const ForceType(this.value);

  final String value;

  static ForceType fromJson(Object? json) =>
      _parseEnum(values, (e) => e.value, json, 'force_type');

  String toJson() => value;
}

enum Mechanic {
  compound('compound'),
  isolation('isolation');

  const Mechanic(this.value);

  final String value;

  static Mechanic fromJson(Object? json) =>
      _parseEnum(values, (e) => e.value, json, 'mechanic');

  String toJson() => value;
}

enum Difficulty {
  beginner('beginner'),
  intermediate('intermediate'),
  advanced('advanced');

  const Difficulty(this.value);

  final String value;

  static Difficulty fromJson(Object? json) =>
      _parseEnum(values, (e) => e.value, json, 'difficulty');

  String toJson() => value;
}

enum BodyPart {
  back('back'),
  chest('chest'),
  core('core'),
  fullBody('full_body'),
  lowerArms('lower_arms'),
  lowerLegs('lower_legs'),
  shoulders('shoulders'),
  upperArms('upper_arms'),
  upperLegs('upper_legs');

  const BodyPart(this.value);

  final String value;

  static BodyPart fromJson(Object? json) =>
      _parseEnum(values, (e) => e.value, json, 'body_part');

  String toJson() => value;
}

enum ExerciseGoal {
  core('core'),
  endurance('endurance'),
  hypertrophy('hypertrophy'),
  mobility('mobility'),
  power('power'),
  rehabilitation('rehabilitation'),
  strength('strength');

  const ExerciseGoal(this.value);

  final String value;

  static ExerciseGoal fromJson(Object? json) =>
      _parseEnum(values, (e) => e.value, json, 'goals');

  String toJson() => value;
}

enum Muscle {
  abductors('abductors'),
  adductors('adductors'),
  anteriorDeltoid('anterior_deltoid'),
  bicepsBrachii('biceps_brachii'),
  brachialis('brachialis'),
  brachioradialis('brachioradialis'),
  erectorSpinae('erector_spinae'),
  forearmExtensors('forearm_extensors'),
  forearmFlexors('forearm_flexors'),
  forearms('forearms'),
  gastrocnemius('gastrocnemius'),
  gluteusMaximus('gluteus_maximus'),
  gluteusMedius('gluteus_medius'),
  hamstrings('hamstrings'),
  hipFlexors('hip_flexors'),
  lateralDeltoid('lateral_deltoid'),
  latissimusDorsi('latissimus_dorsi'),
  obliques('obliques'),
  pectoralisMajor('pectoralis_major'),
  posteriorDeltoid('posterior_deltoid'),
  quadratusLumborum('quadratus_lumborum'),
  quadriceps('quadriceps'),
  rectusAbdominis('rectus_abdominis'),
  rhomboids('rhomboids'),
  serratusAnterior('serratus_anterior'),
  soleus('soleus'),
  supraspinatus('supraspinatus'),
  transverseAbdominis('transverse_abdominis'),
  trapezius('trapezius'),
  tricepsBrachii('triceps_brachii');

  const Muscle(this.value);

  final String value;

  static const _withoutImage = {
    'forearms',
    'quadratus_lumborum',
    'supraspinatus',
  };

  static Muscle fromJson(Object? json) =>
      _parseEnum(values, (e) => e.value, json, 'muscle');

  String toJson() => value;

  String? get imageAsset => _withoutImage.contains(value)
      ? null
      : 'assets/images/muscles/${value.replaceAll('_', '-')}.webp';
}

extension ExerciseCategoryLabel on ExerciseCategory {
  String get label => switch (this) {
    ExerciseCategory.strength => 'Fuerza',
    ExerciseCategory.cardio => 'Cardio',
    ExerciseCategory.olympic => 'Olímpico',
    ExerciseCategory.plyometrics => 'Pliometría',
    ExerciseCategory.stretching => 'Estiramiento',
  };
}

extension ForceTypeLabel on ForceType {
  String get label => switch (this) {
    ForceType.push => 'Empuje',
    ForceType.pull => 'Tracción',
    ForceType.dynamic => 'Dinámico',
    ForceType.static => 'Estático',
  };
}

extension MechanicLabel on Mechanic {
  String get label => switch (this) {
    Mechanic.compound => 'Compuesto',
    Mechanic.isolation => 'Aislamiento',
  };
}

extension DifficultyLabel on Difficulty {
  String get label => switch (this) {
    Difficulty.beginner => 'Principiante',
    Difficulty.intermediate => 'Intermedio',
    Difficulty.advanced => 'Avanzado',
  };
}

extension BodyPartLabel on BodyPart {
  String get label => switch (this) {
    BodyPart.back => 'Espalda',
    BodyPart.chest => 'Pecho',
    BodyPart.core => 'Core',
    BodyPart.fullBody => 'Cuerpo completo',
    BodyPart.lowerArms => 'Antebrazos',
    BodyPart.lowerLegs => 'Piernas inferiores',
    BodyPart.shoulders => 'Hombros',
    BodyPart.upperArms => 'Brazos',
    BodyPart.upperLegs => 'Muslos',
  };
}

extension ExerciseGoalLabel on ExerciseGoal {
  String get label => switch (this) {
    ExerciseGoal.core => 'Core',
    ExerciseGoal.endurance => 'Resistencia',
    ExerciseGoal.hypertrophy => 'Hipertrofia',
    ExerciseGoal.mobility => 'Movilidad',
    ExerciseGoal.power => 'Potencia',
    ExerciseGoal.rehabilitation => 'Rehabilitación',
    ExerciseGoal.strength => 'Fuerza',
  };
}

extension MuscleLabel on Muscle {
  String get label => switch (this) {
    Muscle.abductors => 'Abductores',
    Muscle.adductors => 'Aductores',
    Muscle.anteriorDeltoid => 'Deltoides anterior',
    Muscle.bicepsBrachii => 'Bíceps',
    Muscle.brachialis => 'Braquial',
    Muscle.brachioradialis => 'Braquiorradial',
    Muscle.erectorSpinae => 'Erector de la columna',
    Muscle.forearmExtensors => 'Extensores del antebrazo',
    Muscle.forearmFlexors => 'Flexores del antebrazo',
    Muscle.forearms => 'Antebrazos',
    Muscle.gastrocnemius => 'Gastrocnemio',
    Muscle.gluteusMaximus => 'Glúteo mayor',
    Muscle.gluteusMedius => 'Glúteo medio',
    Muscle.hamstrings => 'Isquiotibiales',
    Muscle.hipFlexors => 'Flexores de cadera',
    Muscle.lateralDeltoid => 'Deltoides lateral',
    Muscle.latissimusDorsi => 'Dorsal ancho',
    Muscle.obliques => 'Oblicuos',
    Muscle.pectoralisMajor => 'Pectoral mayor',
    Muscle.posteriorDeltoid => 'Deltoides posterior',
    Muscle.quadratusLumborum => 'Cuadrado lumbar',
    Muscle.quadriceps => 'Cuádriceps',
    Muscle.rectusAbdominis => 'Recto abdominal',
    Muscle.rhomboids => 'Romboides',
    Muscle.serratusAnterior => 'Serrato anterior',
    Muscle.soleus => 'Sóleo',
    Muscle.supraspinatus => 'Supraespinoso',
    Muscle.transverseAbdominis => 'Transverso abdominal',
    Muscle.trapezius => 'Trapecio',
    Muscle.tricepsBrachii => 'Tríceps',
  };
}

enum Equipment {
  abCrunchMachine('ab_crunch_machine'),
  abWheel('ab_wheel'),
  airBike('air_bike'),
  assistedPullupMachine('assisted_pullup_machine'),
  backExtensionMachine('back_extension_machine'),
  barbell('barbell'),
  battleRope('battle_rope'),
  bicepCurlMachine('bicep_curl_machine'),
  cable('cable'),
  chestFlyMachine('chest_fly_machine'),
  chestPressMachine('chest_press_machine'),
  climbingRope('climbing_rope'),
  dipMachine('dip_machine'),
  dipStation('dip_station'),
  donkeyCalfRaiseMachine('donkey_calf_raise_machine'),
  dumbbell('dumbbell'),
  elliptical('elliptical'),
  ezBar('ez_bar'),
  flatBench('flat_bench'),
  gluteHamDeveloper('glute_ham_developer'),
  hackSquat('hack_squat'),
  hipAbductionMachine('hip_abduction_machine'),
  hipAdductionMachine('hip_adduction_machine'),
  hipThrustMachine('hip_thrust_machine'),
  jumpRope('jump_rope'),
  kettlebell('kettlebell'),
  latPulldownMachine('lat_pulldown_machine'),
  legCurl('leg_curl'),
  legExtension('leg_extension'),
  legPress('leg_press'),
  loopBand('loop_band'),
  pecDeck('pec_deck'),
  plateLoadedLateralRaiseMachine('plate_loaded_lateral_raise_machine'),
  plates('plates'),
  plyoBox('plyo_box'),
  preacherCurlMachine('preacher_curl_machine'),
  pullUpBar('pull_up_bar'),
  resistanceBand('resistance_band'),
  rings('rings'),
  rower('rower'),
  seatedCalfRaiseMachine('seated_calf_raise_machine'),
  shoulderPressMachine('shoulder_press_machine'),
  shrugMachine('shrug_machine'),
  slamBall('slam_ball'),
  sled('sled'),
  smithMachine('smith_machine'),
  stabilityBall('stability_ball'),
  stairClimber('stair_climber'),
  standingCalfRaiseMachine('standing_calf_raise_machine'),
  stationaryBike('stationary_bike'),
  suspensionTrainer('suspension_trainer'),
  trapBar('trap_bar'),
  treadmill('treadmill'),
  tricepExtensionMachine('tricep_extension_machine'),
  wristRoller('wrist_roller');

  const Equipment(this.value);

  final String value;

  static Equipment fromJson(Object? json) =>
      _parseEnum(values, (e) => e.value, json, 'equipment');

  String toJson() => value;

  String get imageAsset =>
      'assets/images/equipment/${value.replaceAll('_', '-')}.webp';
}

extension EquipmentLabel on Equipment {
  String get label => switch (this) {
    Equipment.abCrunchMachine => 'Máquina de abdominales',
    Equipment.abWheel => 'Rueda abdominal',
    Equipment.airBike => 'Bicicleta de aire',
    Equipment.assistedPullupMachine => 'Máquina de dominadas asistidas',
    Equipment.backExtensionMachine => 'Máquina de extensión de espalda',
    Equipment.barbell => 'Barra',
    Equipment.battleRope => 'Cuerda de batalla',
    Equipment.bicepCurlMachine => 'Máquina de curl de bíceps',
    Equipment.cable => 'Polea',
    Equipment.chestFlyMachine => 'Máquina de aperturas',
    Equipment.chestPressMachine => 'Máquina de press de pecho',
    Equipment.climbingRope => 'Cuerda de escalada',
    Equipment.dipMachine => 'Máquina de fondos',
    Equipment.dipStation => 'Estación de fondos',
    Equipment.donkeyCalfRaiseMachine => 'Máquina de gemelos burro',
    Equipment.dumbbell => 'Mancuerna',
    Equipment.elliptical => 'Elíptica',
    Equipment.ezBar => 'Barra EZ',
    Equipment.flatBench => 'Banco plano',
    Equipment.gluteHamDeveloper => 'GHD',
    Equipment.hackSquat => 'Hack squat',
    Equipment.hipAbductionMachine => 'Máquina de abducción de cadera',
    Equipment.hipAdductionMachine => 'Máquina de aducción de cadera',
    Equipment.hipThrustMachine => 'Máquina de hip thrust',
    Equipment.jumpRope => 'Cuerda para saltar',
    Equipment.kettlebell => 'Pesa rusa',
    Equipment.latPulldownMachine => 'Máquina de jalón al pecho',
    Equipment.legCurl => 'Curl femoral',
    Equipment.legExtension => 'Extensión de cuádriceps',
    Equipment.legPress => 'Prensa de piernas',
    Equipment.loopBand => 'Banda elástica',
    Equipment.pecDeck => 'Pec deck',
    Equipment.plateLoadedLateralRaiseMachine =>
      'Elevaciones laterales en máquina',
    Equipment.plates => 'Discos',
    Equipment.plyoBox => 'Cajón pliométrico',
    Equipment.preacherCurlMachine => 'Máquina de curl predicador',
    Equipment.pullUpBar => 'Barra de dominadas',
    Equipment.resistanceBand => 'Banda de resistencia',
    Equipment.rings => 'Anillas',
    Equipment.rower => 'Remo',
    Equipment.seatedCalfRaiseMachine => 'Máquina de gemelos sentado',
    Equipment.shoulderPressMachine => 'Máquina de press de hombros',
    Equipment.shrugMachine => 'Máquina de encogimientos',
    Equipment.slamBall => 'Balón medicinal',
    Equipment.sled => 'Trineo',
    Equipment.smithMachine => 'Máquina Smith',
    Equipment.stabilityBall => 'Balón de estabilidad',
    Equipment.stairClimber => 'Escaladora',
    Equipment.standingCalfRaiseMachine => 'Máquina de gemelos de pie',
    Equipment.stationaryBike => 'Bicicleta estática',
    Equipment.suspensionTrainer => 'Entrenador de suspensión',
    Equipment.trapBar => 'Barra hexagonal',
    Equipment.treadmill => 'Cinta de correr',
    Equipment.tricepExtensionMachine => 'Máquina de extensión de tríceps',
    Equipment.wristRoller => 'Rodillo de muñeca',
  };
}
