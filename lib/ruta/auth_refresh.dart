import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:gym_hub/services/auth_service.dart';

/// Mantiene el estado de sesión y avisa a GoRouter para que reevalúe el
/// redirect cuando el usuario inicia o cierra sesión.
class AuthRefreshNotifier extends ChangeNotifier {
  AuthRefreshNotifier() {
    _suscripcion = AuthService.authStateChanges().listen(_actualizar);
  }

  late final StreamSubscription<User?> _suscripcion;
  User? _usuario;
  bool _inicializado = false;

  User? get usuario => _usuario;

  /// `false` mientras Firebase todavía no restauró la sesión guardada.
  bool get inicializado => _inicializado;

  void _actualizar(User? usuario) {
    _usuario = usuario;
    _inicializado = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _suscripcion.cancel();
    super.dispose();
  }
}
