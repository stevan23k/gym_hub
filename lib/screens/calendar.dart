import 'package:flutter/material.dart';
import 'package:gym_hub/constants.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/models/day_progress.dart';
import 'package:gym_hub/services/calendar_service.dart';
import 'package:gym_hub/services/firebase_paths.dart';
import 'package:intl/intl.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final DateTime _hoy = DateTime.now();
  DateTime _mes = DateTime(DateTime.now().year, DateTime.now().month);
  late Stream<List<DayProgress>> _stream = CalendarService.watchMonth(_mes);

  String _capitalizar(String texto) =>
      texto.isEmpty ? texto : texto[0].toUpperCase() + texto.substring(1);

  bool _mismoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String get _tituloMes => _capitalizar(
    DateFormat(
      context.l10n.dateMonthYearPattern,
      context.l10n.localeName,
    ).format(_mes),
  );

  /// Semanas completas (lunes a domingo) que cubren el mes mostrado.
  List<DateTime> get _celdas {
    final primero = DateTime(_mes.year, _mes.month, 1);
    final inicio = primero.subtract(Duration(days: primero.weekday - 1));
    final ultimo = DateTime(_mes.year, _mes.month + 1, 0);
    final fin = ultimo.add(Duration(days: 7 - ultimo.weekday));

    final celdas = <DateTime>[];
    var dia = inicio;
    while (!dia.isAfter(fin)) {
      celdas.add(dia);
      dia = dia.add(const Duration(days: 1));
    }
    return celdas;
  }

  void _cambiarMes(int delta) {
    setState(() {
      _mes = DateTime(_mes.year, _mes.month + delta);
      _stream = CalendarService.watchMonth(_mes);
    });
  }

  void _irHoy() {
    setState(() {
      _mes = DateTime(_hoy.year, _hoy.month);
      _stream = CalendarService.watchMonth(_mes);
    });
  }

  void _mostrarDetalle(DayProgress progreso, DateTime fecha) {
    final scheme = Theme.of(context).colorScheme;
    final titulo = _capitalizar(
      DateFormat(
        context.l10n.dateFullPattern,
        context.l10n.localeName,
      ).format(fecha),
    );

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.secondary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progreso.percentage,
                      minHeight: 10,
                      backgroundColor: scheme.surfaceContainerHighest,
                      color: scheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  '${progreso.percent}%',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              progreso.isRestDay && !progreso.isTrained
                  ? context.l10n.calendarRestDayDetail
                  : (progreso.total == 0
                        ? context.l10n.calendarNoRoutine
                        : context.l10n.calendarCompletedOf(
                            progreso.completed.toString(),
                            progreso.total.toString(),
                          )),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: scheme.onSurfaceVariant),
            ),
            if (!progreso.isTrained)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  progreso.isRestDay
                      ? context.l10n.calendarScheduledRest
                      : context.l10n.calendarNoActivityRegistered,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: scheme.outline),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                color: scheme.primary,
                onPressed: () => _cambiarMes(-1),
              ),
              Text(
                _tituloMes,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: scheme.primary,
                ),
              ),
              Row(
                children: [
                  TextButton(
                    onPressed: _irHoy,
                    child: Text(context.l10n.calendarToday),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    color: scheme.primary,
                    onPressed: () => _cambiarMes(1),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<DayProgress>>(
            stream: _stream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(color: scheme.primary),
                );
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      context.l10n.calendarLoadError(snapshot.error.toString()),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: scheme.error),
                    ),
                  ),
                );
              }

              final dias = snapshot.data ?? const <DayProgress>[];
              final progresos = {for (final p in dias) p.date: p};
              final entrenados = dias.where((d) => d.isTrained).toList();
              final promedio = entrenados.isEmpty
                  ? 0.0
                  : entrenados.fold<double>(
                          0,
                          (suma, d) => suma + d.percentage,
                        ) /
                        entrenados.length;
              final celdas = _celdas;

              return LayoutBuilder(
                builder: (context, constraints) {
                  final semanas = (celdas.length / 7).ceil();
                  final altoCelda =
                      ((constraints.maxHeight -
                                  190 -
                                  kDockClearance -
                                  (semanas - 1) * 5) /
                              semanas)
                          .clamp(36.0, 52.0)
                          .toDouble();
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      14,
                      6,
                      14,
                      kDockClearance,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 16,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [scheme.primary, scheme.secondary],
                            ),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _Stat(
                                  valor: '${entrenados.length}',
                                  etiqueta: context.l10n.calendarDaysTrained,
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 40,
                                color: scheme.onPrimary.withValues(alpha: 0.5),
                              ),
                              Expanded(
                                child: _Stat(
                                  valor: '${(promedio * 100).round()}%',
                                  etiqueta:
                                      context.l10n.calendarAverageCompletion,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
                          decoration: BoxDecoration(
                            color: scheme.surface,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: scheme.shadow.withValues(alpha: 0.12),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  for (final letra
                                      in context.l10n.weekdayInitials.split(
                                        ',',
                                      ))
                                    Expanded(
                                      child: Center(
                                        child: Text(
                                          letra,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: scheme.primary,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 7,
                                      mainAxisExtent: altoCelda,
                                      crossAxisSpacing: 3,
                                      mainAxisSpacing: 5,
                                    ),
                                itemCount: celdas.length,
                                itemBuilder: (context, index) {
                                  final fecha = celdas[index];
                                  final delMes =
                                      fecha.month == _mes.month &&
                                      fecha.year == _mes.year;
                                  final clave = FirebasePaths.dateKey(fecha);
                                  final progreso = delMes
                                      ? progresos[clave]
                                      : null;
                                  final entrenado =
                                      delMes && (progreso?.isTrained ?? false);
                                  final esDescanso =
                                      delMes &&
                                      (progreso?.isRestDay ?? false) &&
                                      !entrenado;
                                  final esHoy =
                                      delMes && _mismoDia(fecha, _hoy);

                                  final fondo = entrenado
                                      ? scheme.primary
                                      : (esDescanso
                                            ? scheme.tertiaryContainer
                                            : (delMes
                                                  ? scheme
                                                        .surfaceContainerHighest
                                                  : scheme.surface));
                                  final borde = esHoy
                                      ? (esDescanso
                                            ? scheme.tertiary
                                            : scheme.primary)
                                      : (entrenado
                                            ? scheme.primary
                                            : (esDescanso
                                                  ? scheme.tertiary
                                                  : (delMes
                                                        ? scheme.outlineVariant
                                                        : Colors.transparent)));
                                  final colorNumero = entrenado
                                      ? scheme.onPrimary
                                      : (esDescanso
                                            ? scheme.onTertiaryContainer
                                            : (delMes
                                                  ? scheme.onSurface
                                                  : scheme.outline));

                                  return InkWell(
                                    onTap: delMes
                                        ? () => _mostrarDetalle(
                                            progreso ??
                                                DayProgress(
                                                  date: clave,
                                                  completed: 0,
                                                  total: 0,
                                                ),
                                            fecha,
                                          )
                                        : null,
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: fondo,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: borde,
                                          width: esHoy ? 2 : 1,
                                        ),
                                      ),
                                      child: Center(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              '${fecha.day}',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: entrenado || esHoy
                                                    ? FontWeight.bold
                                                    : FontWeight.w500,
                                                color: colorNumero,
                                              ),
                                            ),
                                            if (entrenado) ...[
                                              const SizedBox(height: 1),
                                              Text(
                                                '${progreso!.percent}%',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  color: scheme.onPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                                child: SizedBox(
                                                  width: 24,
                                                  height: 3,
                                                  child:
                                                      LinearProgressIndicator(
                                                        value:
                                                            progreso.percentage,
                                                        backgroundColor: scheme
                                                            .onPrimary
                                                            .withValues(
                                                              alpha: 0.5,
                                                            ),
                                                        color: scheme.onPrimary,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.circle, size: 10, color: scheme.primary),
                            const SizedBox(width: 6),
                            Text(
                              context.l10n.calendarWorkout,
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Icon(
                              Icons.circle_outlined,
                              size: 10,
                              color: scheme.outline,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              context.l10n.calendarNoActivity,
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.valor, required this.etiqueta});

  final String valor;
  final String etiqueta;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Text(
          valor,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: scheme.onPrimary,
          ),
        ),
        Text(
          etiqueta,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: scheme.onPrimary),
        ),
      ],
    );
  }
}
