import 'dart:async';

import '../../widgets/DayCards.dart';
import '../day_banner.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_hub/constants.dart';
import 'package:gym_hub/models/day_progress.dart';
import 'package:gym_hub/ruta/rutas.dart';
import 'package:gym_hub/services/calendar_service.dart';
import 'package:intl/intl.dart';

class Body extends StatefulWidget {
  const Body({super.key});

  @override
  State<Body> createState() => _BodyState();
}

class _BodyState extends State<Body> {
  late DateTime now;
  late String dayWeek;
  late Timer timer;

  @override
  void initState() {
    super.initState();
    actualizar();
    timer = Timer.periodic(Duration(seconds: 1), (_) => actualizar());
  }

  void actualizar() {
    setState(() {
      now = DateTime.now();
      dayWeek = DateFormat('EEEE', 'es').format(now);
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DayBanner(title: dayWeek),
        Expanded(
          child: SingleChildScrollView(
            child: ContainersMain(weekday: now.weekday),
          ),
        ),
      ],
    );
  }
}

const _diasSemana = kDiasSemana;

class ContainersMain extends StatefulWidget {
  const ContainersMain({super.key, required this.weekday});

  final int weekday;

  @override
  State<ContainersMain> createState() => _ContainersMainState();
}

class _ContainersMainState extends State<ContainersMain> {
  int? _selected;

  /// Avance en tiempo real de cada día de la semana actual.
  late final List<Stream<DayProgress>> _progressStreams = [
    for (final day in _diasSemana) CalendarService.watchDay(day),
  ];

  DayCardVariant _variantFor(int index) {
    if (index + 1 == _selected) return DayCardVariant.selected;
    if (index + 1 == widget.weekday) return DayCardVariant.today;
    return DayCardVariant.normal;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < _diasSemana.length; i++)
          StreamBuilder<DayProgress>(
            stream: _progressStreams[i],
            builder: (context, snapshot) {
              final progress = snapshot.data;
              final isRestDay = progress?.isRestDay ?? false;
              return DayCard(
                day: _diasSemana[i],
                variant: _variantFor(i),
                isRestDay: isRestDay,
                progress: progress,
                onTap: () async {
                  setState(() => _selected = i + 1);
                  await context.push<void>(
                    Rutas.dia(_diasSemana[i]),
                    extra: isRestDay,
                  );
                  if (mounted) setState(() => _selected = null);
                },
              );
            },
          ),
      ],
    );
  }
}
