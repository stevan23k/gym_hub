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
  String get label => labels.es;
  ExerciseLabels get labels => switch (this) {
    ExerciseCategory.strength => const ExerciseLabels(
      'Fuerza',
      'Strength',
      'Krafttraining',
    ),
    ExerciseCategory.cardio => const ExerciseLabels(
      'Cardio',
      'Cardio',
      'Cardio',
    ),
    ExerciseCategory.olympic => const ExerciseLabels(
      'Olímpico',
      'Olympic lifting',
      'Olympisches Gewichtheben',
    ),
    ExerciseCategory.plyometrics => const ExerciseLabels(
      'Pliometría',
      'Plyometrics',
      'Plyometrie',
    ),
    ExerciseCategory.stretching => const ExerciseLabels(
      'Estiramiento',
      'Stretching',
      'Dehnen',
    ),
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
  String get label => labels.es;
  ExerciseLabels get labels => switch (this) {
    Difficulty.beginner => const ExerciseLabels(
      'Principiante',
      'Beginner',
      'Anfänger',
    ),
    Difficulty.intermediate => const ExerciseLabels(
      'Intermedio',
      'Intermediate',
      'Fortgeschritten',
    ),
    Difficulty.advanced => const ExerciseLabels(
      'Avanzado',
      'Advanced',
      'Profi',
    ),
  };
}

extension BodyPartLabel on BodyPart {
  String get label => labels.es;
  ExerciseLabels get labels => switch (this) {
    BodyPart.back => const ExerciseLabels('Espalda', 'Back', 'Rücken'),
    BodyPart.chest => const ExerciseLabels('Pecho', 'Chest', 'Brust'),
    BodyPart.core => const ExerciseLabels('Core', 'Core', 'Rumpf'),
    BodyPart.fullBody => const ExerciseLabels(
      'Cuerpo completo',
      'Full body',
      'Ganzkörper',
    ),
    BodyPart.lowerArms => const ExerciseLabels(
      'Antebrazos',
      'Lower arms',
      'Unterarme',
    ),
    BodyPart.lowerLegs => const ExerciseLabels(
      'Piernas inferiores',
      'Lower legs',
      'Unterschenkel',
    ),
    BodyPart.shoulders => const ExerciseLabels(
      'Hombros',
      'Shoulders',
      'Schultern',
    ),
    BodyPart.upperArms => const ExerciseLabels(
      'Brazos',
      'Upper arms',
      'Oberarme',
    ),
    BodyPart.upperLegs => const ExerciseLabels(
      'Muslos',
      'Upper legs',
      'Oberschenkel',
    ),
  };
}

extension ExerciseGoalLabel on ExerciseGoal {
  String get label => labels.es;
  ExerciseLabels get labels => switch (this) {
    ExerciseGoal.core => const ExerciseLabels('Core', 'Core', 'Rumpf'),
    ExerciseGoal.endurance => const ExerciseLabels(
      'Resistencia',
      'Endurance',
      'Ausdauer',
    ),
    ExerciseGoal.hypertrophy => const ExerciseLabels(
      'Hipertrofia',
      'Hypertrophy',
      'Muskelaufbau',
    ),
    ExerciseGoal.mobility => const ExerciseLabels(
      'Movilidad',
      'Mobility',
      'Beweglichkeit',
    ),
    ExerciseGoal.power => const ExerciseLabels(
      'Potencia',
      'Power',
      'Schnellkraft',
    ),
    ExerciseGoal.rehabilitation => const ExerciseLabels(
      'Rehabilitación',
      'Rehabilitation',
      'Rehabilitation',
    ),
    ExerciseGoal.strength => const ExerciseLabels(
      'Fuerza',
      'Strength',
      'Kraft',
    ),
  };
}

extension MuscleLabel on Muscle {
  String get label => labels.es;
  ExerciseLabels get labels => switch (this) {
    Muscle.abductors => const ExerciseLabels(
      'Abductores',
      'Abductors',
      'Abduktoren',
    ),
    Muscle.adductors => const ExerciseLabels(
      'Aductores',
      'Adductors',
      'Adduktoren',
    ),
    Muscle.anteriorDeltoid => const ExerciseLabels(
      'Deltoides anterior',
      'Anterior deltoid',
      'Vorderer Deltamuskel',
    ),
    Muscle.bicepsBrachii => const ExerciseLabels('Bíceps', 'Biceps', 'Bizeps'),
    Muscle.brachialis => const ExerciseLabels(
      'Braquial',
      'Brachialis',
      'Oberarmmuskel',
    ),
    Muscle.brachioradialis => const ExerciseLabels(
      'Braquiorradial',
      'Brachioradialis',
      'Oberarmspeichenmuskel',
    ),
    Muscle.erectorSpinae => const ExerciseLabels(
      'Erector de la columna',
      'Erector spinae',
      'Rückenstrecker',
    ),
    Muscle.forearmExtensors => const ExerciseLabels(
      'Extensores del antebrazo',
      'Forearm extensors',
      'Unterarmstrecker',
    ),
    Muscle.forearmFlexors => const ExerciseLabels(
      'Flexores del antebrazo',
      'Forearm flexors',
      'Unterarmbeuger',
    ),
    Muscle.forearms => const ExerciseLabels(
      'Antebrazos',
      'Forearms',
      'Unterarme',
    ),
    Muscle.gastrocnemius => const ExerciseLabels(
      'Gastrocnemio',
      'Gastrocnemius',
      'Zwillingswadenmuskel',
    ),
    Muscle.gluteusMaximus => const ExerciseLabels(
      'Glúteo mayor',
      'Gluteus maximus',
      'Großer Gesäßmuskel',
    ),
    Muscle.gluteusMedius => const ExerciseLabels(
      'Glúteo medio',
      'Gluteus medius',
      'Mittlerer Gesäßmuskel',
    ),
    Muscle.hamstrings => const ExerciseLabels(
      'Isquiotibiales',
      'Hamstrings',
      'Hintere Oberschenkelmuskulatur',
    ),
    Muscle.hipFlexors => const ExerciseLabels(
      'Flexores de cadera',
      'Hip flexors',
      'Hüftbeuger',
    ),
    Muscle.lateralDeltoid => const ExerciseLabels(
      'Deltoides lateral',
      'Lateral deltoid',
      'Seitlicher Deltamuskel',
    ),
    Muscle.latissimusDorsi => const ExerciseLabels(
      'Dorsal ancho',
      'Latissimus dorsi',
      'Breiter Rückenmuskel',
    ),
    Muscle.obliques => const ExerciseLabels(
      'Oblicuos',
      'Obliques',
      'Schräge Bauchmuskeln',
    ),
    Muscle.pectoralisMajor => const ExerciseLabels(
      'Pectoral mayor',
      'Pectoralis major',
      'Großer Brustmuskel',
    ),
    Muscle.posteriorDeltoid => const ExerciseLabels(
      'Deltoides posterior',
      'Posterior deltoid',
      'Hinterer Deltamuskel',
    ),
    Muscle.quadratusLumborum => const ExerciseLabels(
      'Cuadrado lumbar',
      'Quadratus lumborum',
      'Quadratischer Lendenmuskel',
    ),
    Muscle.quadriceps => const ExerciseLabels(
      'Cuádriceps',
      'Quadriceps',
      'Quadrizeps',
    ),
    Muscle.rectusAbdominis => const ExerciseLabels(
      'Recto abdominal',
      'Rectus abdominis',
      'Gerader Bauchmuskel',
    ),
    Muscle.rhomboids => const ExerciseLabels(
      'Romboides',
      'Rhomboids',
      'Rautenmuskeln',
    ),
    Muscle.serratusAnterior => const ExerciseLabels(
      'Serrato anterior',
      'Serratus anterior',
      'Vorderer Sägemuskel',
    ),
    Muscle.soleus => const ExerciseLabels('Sóleo', 'Soleus', 'Schollenmuskel'),
    Muscle.supraspinatus => const ExerciseLabels(
      'Supraespinoso',
      'Supraspinatus',
      'Obergrätenmuskel',
    ),
    Muscle.transverseAbdominis => const ExerciseLabels(
      'Transverso abdominal',
      'Transverse abdominis',
      'Querer Bauchmuskel',
    ),
    Muscle.trapezius => const ExerciseLabels(
      'Trapecio',
      'Trapezius',
      'Trapezmuskel',
    ),
    Muscle.tricepsBrachii => const ExerciseLabels(
      'Tríceps',
      'Triceps',
      'Trizeps',
    ),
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
  String get label => labels.es;
  ExerciseLabels get labels => switch (this) {
    Equipment.abCrunchMachine => const ExerciseLabels(
      'Máquina de abdominales',
      'Ab crunch machine',
      'Bauchmaschine',
    ),
    Equipment.abWheel => const ExerciseLabels(
      'Rueda abdominal',
      'Ab wheel',
      'Bauchroller',
    ),
    Equipment.airBike => const ExerciseLabels(
      'Bicicleta de aire',
      'Air bike',
      'Airbike',
    ),
    Equipment.assistedPullupMachine => const ExerciseLabels(
      'Máquina de dominadas asistidas',
      'Assisted pull-up machine',
      'Klimmzugmaschine',
    ),
    Equipment.backExtensionMachine => const ExerciseLabels(
      'Máquina de extensión de espalda',
      'Back extension machine',
      'Rückenstrecker',
    ),
    Equipment.barbell => const ExerciseLabels('Barra', 'Barbell', 'Langhantel'),
    Equipment.battleRope => const ExerciseLabels(
      'Cuerda de batalla',
      'Battle rope',
      'Schwungseil',
    ),
    Equipment.bicepCurlMachine => const ExerciseLabels(
      'Máquina de curl de bíceps',
      'Bicep curl machine',
      'Bizepsmaschine',
    ),
    Equipment.cable => const ExerciseLabels('Polea', 'Cable', 'Kabelzug'),
    Equipment.chestFlyMachine => const ExerciseLabels(
      'Máquina de aperturas',
      'Chest fly machine',
      'Butterfly-Maschine',
    ),
    Equipment.chestPressMachine => const ExerciseLabels(
      'Máquina de press de pecho',
      'Chest press machine',
      'Brustpresse',
    ),
    Equipment.climbingRope => const ExerciseLabels(
      'Cuerda de escalada',
      'Climbing rope',
      'Kletterseil',
    ),
    Equipment.dipMachine => const ExerciseLabels(
      'Máquina de fondos',
      'Dip machine',
      'Dipmaschine',
    ),
    Equipment.dipStation => const ExerciseLabels(
      'Estación de fondos',
      'Dip station',
      'Dipstation',
    ),
    Equipment.donkeyCalfRaiseMachine => const ExerciseLabels(
      'Máquina de gemelos burro',
      'Donkey calf raise machine',
      'Donkey-Wadenmaschine',
    ),
    Equipment.dumbbell => const ExerciseLabels(
      'Mancuerna',
      'Dumbbell',
      'Kurzhantel',
    ),
    Equipment.elliptical => const ExerciseLabels(
      'Elíptica',
      'Elliptical',
      'Crosstrainer',
    ),
    Equipment.ezBar => const ExerciseLabels('Barra EZ', 'EZ bar', 'SZ-Stange'),
    Equipment.flatBench => const ExerciseLabels(
      'Banco plano',
      'Flat bench',
      'Flachbank',
    ),
    Equipment.gluteHamDeveloper => const ExerciseLabels(
      'GHD',
      'Glute-ham developer',
      'GHD',
    ),
    Equipment.hackSquat => const ExerciseLabels(
      'Hack squat',
      'Hack squat',
      'Hackenschmidt-Maschine',
    ),
    Equipment.hipAbductionMachine => const ExerciseLabels(
      'Máquina de abducción de cadera',
      'Hip abduction machine',
      'Abduktorenmaschine',
    ),
    Equipment.hipAdductionMachine => const ExerciseLabels(
      'Máquina de aducción de cadera',
      'Hip adduction machine',
      'Adduktorenmaschine',
    ),
    Equipment.hipThrustMachine => const ExerciseLabels(
      'Máquina de hip thrust',
      'Hip thrust machine',
      'Hip-Thrust-Maschine',
    ),
    Equipment.jumpRope => const ExerciseLabels(
      'Cuerda para saltar',
      'Jump rope',
      'Springseil',
    ),
    Equipment.kettlebell => const ExerciseLabels(
      'Pesa rusa',
      'Kettlebell',
      'Kettlebell',
    ),
    Equipment.latPulldownMachine => const ExerciseLabels(
      'Máquina de jalón al pecho',
      'Lat pulldown machine',
      'Latzug',
    ),
    Equipment.legCurl => const ExerciseLabels(
      'Curl femoral',
      'Leg curl',
      'Beinbeuger',
    ),
    Equipment.legExtension => const ExerciseLabels(
      'Extensión de cuádriceps',
      'Leg extension',
      'Beinstrecker',
    ),
    Equipment.legPress => const ExerciseLabels(
      'Prensa de piernas',
      'Leg press',
      'Beinpresse',
    ),
    Equipment.loopBand => const ExerciseLabels(
      'Banda elástica',
      'Loop band',
      'Miniband',
    ),
    Equipment.pecDeck => const ExerciseLabels(
      'Pec deck',
      'Pec deck',
      'Butterfly',
    ),
    Equipment.plateLoadedLateralRaiseMachine => const ExerciseLabels(
      'Elevaciones laterales en máquina',
      'Plate loaded lateral raise machine',
      'Seithebemaschine',
    ),
    Equipment.plates => const ExerciseLabels(
      'Discos',
      'Plates',
      'Hantelscheiben',
    ),
    Equipment.plyoBox => const ExerciseLabels(
      'Cajón pliométrico',
      'Plyo box',
      'Sprungbox',
    ),
    Equipment.preacherCurlMachine => const ExerciseLabels(
      'Máquina de curl predicador',
      'Preacher curl machine',
      'Scottcurl-Maschine',
    ),
    Equipment.pullUpBar => const ExerciseLabels(
      'Barra de dominadas',
      'Pull-up bar',
      'Klimmzugstange',
    ),
    Equipment.resistanceBand => const ExerciseLabels(
      'Banda de resistencia',
      'Resistance band',
      'Widerstandsband',
    ),
    Equipment.rings => const ExerciseLabels('Anillas', 'Rings', 'Ringe'),
    Equipment.rower => const ExerciseLabels('Remo', 'Rower', 'Rudergerät'),
    Equipment.seatedCalfRaiseMachine => const ExerciseLabels(
      'Máquina de gemelos sentado',
      'Seated calf raise machine',
      'Wadenmaschine sitzend',
    ),
    Equipment.shoulderPressMachine => const ExerciseLabels(
      'Máquina de press de hombros',
      'Shoulder press machine',
      'Schulterpresse',
    ),
    Equipment.shrugMachine => const ExerciseLabels(
      'Máquina de encogimientos',
      'Shrug machine',
      'Schulterhebemaschine',
    ),
    Equipment.slamBall => const ExerciseLabels(
      'Balón medicinal',
      'Slam ball',
      'Medizinball',
    ),
    Equipment.sled => const ExerciseLabels(
      'Trineo',
      'Sled',
      'Gewichtsschlitten',
    ),
    Equipment.smithMachine => const ExerciseLabels(
      'Máquina Smith',
      'Smith machine',
      'Multipresse',
    ),
    Equipment.stabilityBall => const ExerciseLabels(
      'Balón de estabilidad',
      'Stability ball',
      'Gymnastikball',
    ),
    Equipment.stairClimber => const ExerciseLabels(
      'Escaladora',
      'Stair climber',
      'Treppensteiger',
    ),
    Equipment.standingCalfRaiseMachine => const ExerciseLabels(
      'Máquina de gemelos de pie',
      'Standing calf raise machine',
      'Wadenmaschine stehend',
    ),
    Equipment.stationaryBike => const ExerciseLabels(
      'Bicicleta estática',
      'Stationary bike',
      'Heimtrainer',
    ),
    Equipment.suspensionTrainer => const ExerciseLabels(
      'Entrenador de suspensión',
      'Suspension trainer',
      'Schlingentrainer',
    ),
    Equipment.trapBar => const ExerciseLabels(
      'Barra hexagonal',
      'Trap bar',
      'Trap Bar',
    ),
    Equipment.treadmill => const ExerciseLabels(
      'Cinta de correr',
      'Treadmill',
      'Laufband',
    ),
    Equipment.tricepExtensionMachine => const ExerciseLabels(
      'Máquina de extensión de tríceps',
      'Tricep extension machine',
      'Trizepsmaschine',
    ),
    Equipment.wristRoller => const ExerciseLabels(
      'Rodillo de muñeca',
      'Wrist roller',
      'Handgelenkroller',
    ),
  };
}

class ExerciseLabels {
  const ExerciseLabels(this.es, this.en, this.de);
  final String es;
  final String en;
  final String de;
  String localized(String code) => switch (code) {
    'en' => en,
    'de' => de,
    _ => es,
  };
  String get searchText => '$es $en $de';
}
