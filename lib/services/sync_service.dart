import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:gym_hub/models/day.dart';
import 'package:gym_hub/services/firebase_paths.dart';
import 'package:gym_hub/services/local_database.dart';

/// Mantiene sincronizados SQLite (local) y Firestore (remoto).
class SyncService {
  static bool _sincronizando = false;
  static bool _reintentar = false;
  static bool _descargando = false;

  /// Envía a Firestore los cambios locales pendientes.
  ///
  /// Si no hay conexión, no lanza error: las filas quedan marcadas como
  /// pendientes y se reintenta en la próxima sincronización.
  static Future<void> pushPending() async {
    if (FirebaseAuth.instance.currentUser == null) return;
    if (_sincronizando) {
      _reintentar = true;
      return;
    }
    _sincronizando = true;

    try {
      do {
        _reintentar = false;
        final uid = FirebasePaths.uid;

        for (final pendiente in await LocalDatabase.pendingRoutines(uid)) {
          await FirebasePaths.routines(uid).doc(pendiente.day).set({
            ...pendiente.routine.toJson(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          await LocalDatabase.markRoutineSynced(
            uid,
            pendiente.day,
            pendiente.updatedAt,
          );
        }

        for (final pendiente in await LocalDatabase.pendingHistory(uid)) {
          await FirebasePaths.history(uid).doc(pendiente.date).set({
            'date': pendiente.date,
            'dayName': pendiente.dayName,
            'completed': pendiente.completed.toList(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          await LocalDatabase.markHistorySynced(
            uid,
            pendiente.date,
            pendiente.updatedAt,
          );
        }
      } while (_reintentar);
    } catch (e) {
      // Sin conexión: se reintenta al volver a estar online.
      debugPrint('Cambios locales pendientes de sincronizar: $e');
    } finally {
      _sincronizando = false;
    }
  }

  /// Descarga todos los datos remotos del usuario y los guarda en SQLite.
  ///
  /// Nunca sobrescribe filas que tengan cambios locales pendientes.
  static Future<void> pullAll() async {
    if (_descargando || FirebaseAuth.instance.currentUser == null) return;
    _descargando = true;

    try {
      final uid = FirebasePaths.uid;

      final rutinas = await FirebasePaths.routines(uid).get();
      for (final doc in rutinas.docs) {
        if (await LocalDatabase.isRoutinePending(uid, doc.id)) continue;
        await LocalDatabase.saveRoutine(
          uid: uid,
          day: doc.id,
          routine: DayRoutine.fromJson(doc.data()),
          pending: false,
        );
      }

      final historial = await FirebasePaths.history(uid).get();
      for (final doc in historial.docs) {
        if (await LocalDatabase.isHistoryPending(uid, doc.id)) continue;
        final datos = doc.data();
        await LocalDatabase.saveHistory(
          uid: uid,
          date: doc.id,
          dayName: datos['dayName'] as String? ?? doc.id,
          completed: (datos['completed'] as List? ?? const []).cast<String>(),
          pending: false,
        );
      }
    } catch (e) {
      // Sin conexión: se usan los datos que ya están en SQLite.
      debugPrint('No se pudo descargar datos remotos: $e');
    } finally {
      _descargando = false;
    }

    await pushPending();
  }
}
