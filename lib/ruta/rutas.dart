/// Rutas de la app.
///
/// Las rutas de las pestañas principales viven en [AppTab]; acá se centralizan
/// las rutas de autenticación y las rutas hijas (día, agregar, editar) para
/// que ninguna pantalla arme URLs a mano.
class Rutas {
  static const String splash = '/';
  static const String login = '/login';
  static const String registro = '/register';

  static const String inicio = '/home';
  static const String calendario = '/calendar';
  static const String estadisticas = '/stats';
  static const String configuracion = '/settings';

  static const String apariencia = '$configuracion/appearance';

  static String dia(String dayName) =>
      '$inicio/day/${Uri.encodeComponent(dayName)}';

  static String agregarEjercicio(String dayName) => '${dia(dayName)}/add';

  static String editarEjercicio(String dayName, int index) =>
      '${dia(dayName)}/edit/$index';
}
