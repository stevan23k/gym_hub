import 'package:firebase_auth/firebase_auth.dart';
import 'package:gym_hub/l10n/localization.dart';

class AuthService {
  static FirebaseAuth get _auth => FirebaseAuth.instance;

  static User? get usuario => _auth.currentUser;

  static Stream<User?> authStateChanges() => _auth.authStateChanges();

  static Future<UserCredential> registrarse({
    required String email,
    required String password,
  }) {
    return _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  static Future<UserCredential> iniciarSesion({
    required String email,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  static Future<void> cerrarSesion() => _auth.signOut();

  static String mensajeError(FirebaseAuthException e, AppLocalizations l) {
    switch (e.code) {
      case 'invalid-email':
        return l.authInvalidEmail;
      case 'email-already-in-use':
        return l.authEmailInUse;
      case 'weak-password':
        return l.authWeakPassword;
      case 'user-not-found':
        return l.authUserNotFound;
      case 'wrong-password':
      case 'invalid-credential':
        return l.authWrongPassword;
      case 'too-many-requests':
        return l.authTooManyRequests;
      case 'network-request-failed':
        return l.authNetworkError;
      case 'operation-not-allowed':
        return l.authOperationNotAllowed;
      default:
        return l.errorGeneric;
    }
  }
}
