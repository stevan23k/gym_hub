import 'dart:async';

import 'package:audio_control/audio_control.dart';
import 'package:audio_control/media_app_details.dart';
import 'package:audio_control/media_info.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Controla la música que otras apps están reproduciendo en Android.
///
/// Android solo permite leer y controlar sesiones multimedia ajenas con el
/// permiso de acceso a notificaciones. Por eso el panel muestra primero un
/// botón para concederlo y, una vez concedido, se conecta a la sesión activa.
class MediaService extends ChangeNotifier {
  MediaService._();

  static final MediaService instance = MediaService._();

  static const _permissionChannel = MethodChannel('gym_hub/media_permission');

  static bool get _isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool _started = false;
  bool _hasAccess = false;
  bool _checkingAccess = false;
  bool _initialized = false;
  bool _refreshing = false;
  String? _activePackage;
  String? _error;
  List<MediaAppDetails> _activeApps = const [];
  MediaInfo? _info;

  final _stateController = StreamController<MediaInfo>.broadcast();
  final _appsController = StreamController<List<MediaAppDetails>>.broadcast();
  final _destroyedController = StreamController<void>.broadcast();

  bool get isSupported => _isSupported;
  bool get hasAccess => _hasAccess;
  bool get checkingAccess => _checkingAccess;
  bool get isRefreshing => _refreshing;
  List<MediaAppDetails> get activeApps => _activeApps;
  MediaInfo? get info => _info;
  String? get error => _error;

  bool get isPlaying => _info?.state == PlaybackState.PLAYING;
  bool get isBusy =>
      _info?.state == PlaybackState.BUFFERING ||
      _info?.state == PlaybackState.CONNECTING;

  /// Registra los listeners del plugin y comprueba el permiso actual.
  ///
  /// No abre los ajustes del sistema: el usuario debe pulsar "Activar" en el
  /// panel multimedia para conceder el acceso.
  Future<void> start() async {
    if (!_isSupported) return;
    if (_started) return;
    _started = true;

    AudioControl.instance.setStateChangeListener(_stateController);
    AudioControl.instance.setSessionChangedListener(_appsController);
    AudioControl.instance.setSessionDestroyedListener(_destroyedController);

    _stateController.stream.listen(_onInfo);
    _appsController.stream.listen(_onApps);
    _destroyedController.stream.listen((_) => _onDestroyed());

    await checkAccess();
  }

  /// Comprueba si el permiso está concedido y, si es así, conecta la sesión.
  Future<void> checkAccess() async {
    if (!_isSupported || !_started) return;

    bool granted;
    try {
      granted =
          await _permissionChannel.invokeMethod<bool>(
            'hasNotificationAccess',
          ) ??
          false;
    } catch (e) {
      debugPrint('MediaService.checkAccess: $e');
      granted = false;
    }

    if (!granted) {
      final changed =
          _hasAccess ||
          _info != null ||
          _activeApps.isNotEmpty ||
          _error != null;
      _hasAccess = false;
      _initialized = false;
      _info = null;
      _activeApps = const [];
      _activePackage = null;
      _error = null;
      if (changed) notifyListeners();
      return;
    }

    _hasAccess = true;

    if (!_initialized) {
      try {
        _initialized = await AudioControl.instance.initialize() ?? false;
      } catch (e) {
        debugPrint('MediaService.initialize: $e');
        _initialized = false;
      }

      if (!_initialized) {
        _hasAccess = false;
        notifyListeners();
        return;
      }
    }

    await refresh();
  }

  /// Abre los ajustes de acceso a notificaciones si hace falta.
  Future<void> requestAccess() async {
    if (!_isSupported || _checkingAccess) return;

    _checkingAccess = true;
    _error = null;
    notifyListeners();

    try {
      // initialize() abre los ajustes del sistema y devuelve false mientras
      // el permiso no esté concedido. Al volver a la app se reintenta.
      final granted = await AudioControl.instance.initialize() ?? false;
      _initialized = granted;
      _hasAccess = granted;

      if (granted) {
        _checkingAccess = false;
        notifyListeners();
        await refresh();
        return;
      }
    } catch (e) {
      debugPrint('MediaService.requestAccess: $e');
      _error = 'No se pudo abrir el permiso de acceso a notificaciones.';
    } finally {
      _checkingAccess = false;
      notifyListeners();
    }
  }

  /// Vuelve a consultar las sesiones activas.
  Future<void> refresh() async {
    if (!_isSupported || !_hasAccess || !_initialized || _refreshing) return;

    _refreshing = true;
    _error = null;
    notifyListeners();

    try {
      final apps = await AudioControl.instance.getActiveSession();
      _activeApps = apps;

      if (apps.isEmpty) {
        _info = null;
        _activePackage = null;
      } else {
        final target = apps.first;
        if (target.packageName != _activePackage) {
          await _connect(target.packageName);
        }
      }
    } catch (e) {
      debugPrint('MediaService.refresh: $e');
      _error = 'No se pudo leer la música en reproducción.';
    } finally {
      _refreshing = false;
      notifyListeners();
    }
  }

  /// Se llama al volver del segundo plano (por ejemplo, tras conceder permiso).
  Future<void> onAppResumed() async {
    if (!_started) return;
    await checkAccess();
  }

  Future<void> togglePlayback() async {
    final current = _info;
    if (current == null) return;
    await _send(
      current.state == PlaybackState.PLAYING
          ? PlayerActions.PAUSE
          : PlayerActions.PLAY,
    );
  }

  Future<void> previous() => _send(PlayerActions.SKIP_TO_PREVIOUS);

  Future<void> next() => _send(PlayerActions.SKIP_TO_NEXT);

  Future<void> _connect(String packageName) async {
    try {
      final connected = await AudioControl.instance.controlMediaApp(
        packageName,
      );
      if (connected) {
        _activePackage = packageName;
      } else {
        _error = 'No se pudo conectar con la app de música.';
      }
    } catch (e) {
      debugPrint('MediaService._connect: $e');
      _error = 'No se pudo conectar con la app de música.';
    }
  }

  Future<void> _send(PlayerActions action) async {
    if (!_hasAccess) return;
    try {
      await AudioControl.instance.sendAction(action);
    } catch (e) {
      debugPrint('MediaService._send($action): $e');
    }
  }

  void _onInfo(MediaInfo info) {
    _info = info;
    _error = null;
    notifyListeners();
  }

  void _onApps(List<MediaAppDetails> apps) {
    _activeApps = apps;

    if (apps.isEmpty) {
      _info = null;
      _activePackage = null;
      notifyListeners();
      return;
    }

    final target = apps.first;
    if (target.packageName != _activePackage) {
      unawaited(_connect(target.packageName));
    }
    notifyListeners();
  }

  void _onDestroyed() {
    _info = null;
    _activePackage = null;
    notifyListeners();
    unawaited(refresh());
  }
}
