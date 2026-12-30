import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audio_control/media_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/services/media_service.dart';
import 'package:gym_hub/services/streak_service.dart';
import 'package:intl/intl.dart';

class DayBanner extends StatefulWidget {
  const DayBanner({
    super.key,
    required this.title,
    this.color,
    this.foregroundColor,
  });

  final String title;
  final Color? color;
  final Color? foregroundColor;

  @override
  State<DayBanner> createState() => _DayBannerState();
}

class _DayBannerState extends State<DayBanner> with WidgetsBindingObserver {
  late Timer _timer;
  late String _hour;
  final PageController _pageController = PageController();
  int _page = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _hour = _currentHour();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _hour = _currentHour());
    });
    unawaited(MediaService.instance.start());
  }

  String _currentHour() => DateFormat('HH:mm:ss').format(DateTime.now());

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(MediaService.instance.onAppResumed());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = widget.color ?? scheme.primary;
    final foreground = widget.foregroundColor ?? scheme.onPrimary;
    final size = MediaQuery.of(context).size;

    return ClipRRect(
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(60),
        bottomRight: Radius.circular(60),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: math.max(size.height * 0.2 - 50, 150),
        color: accent,
        child: _BannerColors(
          foreground: foreground,
          accent: accent,
          child: Stack(
            children: [
              PageView(
                controller: _pageController,
                onPageChanged: (page) => setState(() => _page = page),
                children: [
                  _TodayPage(title: widget.title, hour: _hour),
                  const _MediaPage(),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 5,
                child: _PageIndicator(
                  page: _page,
                  onSelected: (page) => _pageController.animateToPage(
                    page,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Colores derivados del acento del banner para que todos sus elementos
/// mantengan contraste sin usar blancos fijos.
class _BannerColors extends InheritedWidget {
  const _BannerColors({
    required this.foreground,
    required this.accent,
    required super.child,
  });

  final Color foreground;
  final Color accent;

  static _BannerColors of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_BannerColors>()!;
  }

  @override
  bool updateShouldNotify(_BannerColors oldWidget) {
    return foreground != oldWidget.foreground || accent != oldWidget.accent;
  }
}

class _TodayPage extends StatelessWidget {
  const _TodayPage({required this.title, required this.hour});

  final String title;
  final String hour;

  @override
  Widget build(BuildContext context) {
    final palette = _BannerColors.of(context);

    return Padding(
      padding: const EdgeInsets.only(left: 35, right: 24, bottom: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: palette.foreground,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                LucideIcons.clock,
                color: palette.foreground.withValues(alpha: 0.7),
                size: 20,
              ),
              const SizedBox(width: 6),
              Text(
                hour,
                style: TextStyle(
                  fontSize: 18,
                  color: palette.foreground.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(width: 20),
              Icon(LucideIcons.flame, color: palette.foreground, size: 24),
              const SizedBox(width: 6),
              StreamBuilder<int>(
                stream: StreakService.watchStreak(),
                builder: (context, snapshot) {
                  final racha = snapshot.data ?? 0;
                  return Text(
                    '$racha',
                    style: TextStyle(
                      color: palette.foreground,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Panel derecho del header: controla la música de otras apps.
class _MediaPage extends StatelessWidget {
  const _MediaPage();

  @override
  Widget build(BuildContext context) {
    final service = MediaService.instance;

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
      child: Center(
        child: AnimatedBuilder(
          animation: service,
          builder: (context, _) {
            if (!service.isSupported) {
              return _MediaMessage(
                icon: LucideIcons.headphones,
                title: context.l10n.mediaAndroidOnly,
                subtitle: context.l10n.mediaAndroidOnlySubtitle,
              );
            }

            if (!service.hasAccess) {
              return _AccessPrompt(service: service);
            }

            final info = service.info;
            if (info == null) {
              return _NoSession(service: service);
            }

            return _NowPlaying(service: service, info: info);
          },
        ),
      ),
    );
  }
}

class _AccessPrompt extends StatelessWidget {
  const _AccessPrompt({required this.service});

  final MediaService service;

  @override
  Widget build(BuildContext context) {
    final palette = _BannerColors.of(context);

    return Row(
      children: [
        _IconBadge(icon: LucideIcons.headphones),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.mediaControlTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: palette.foreground,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                context.l10n.mediaControlSubtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.2,
                  color: palette.foreground.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        if (service.checkingAccess)
          SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: palette.foreground,
            ),
          )
        else
          FilledButton(
            onPressed: service.requestAccess,
            style: FilledButton.styleFrom(
              backgroundColor: palette.foreground,
              foregroundColor: palette.accent,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              minimumSize: const Size(0, 34),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            child: Text(context.l10n.mediaActivate),
          ),
      ],
    );
  }
}

class _NoSession extends StatelessWidget {
  const _NoSession({required this.service});

  final MediaService service;

  @override
  Widget build(BuildContext context) {
    final palette = _BannerColors.of(context);
    final subtitle = switch (service.error) {
      MediaFailure.permission => context.l10n.mediaPermissionError,
      MediaFailure.read => context.l10n.mediaReadError,
      MediaFailure.connect => context.l10n.mediaConnectError,
      null =>
        (service.isRefreshing
            ? context.l10n.mediaSearching
            : context.l10n.mediaPlaySomething),
    };

    return Row(
      children: [
        const _IconBadge(icon: LucideIcons.music),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.mediaNoSessionTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: palette.foreground,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.2,
                  color: palette.foreground.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: service.isRefreshing ? null : service.refresh,
          tooltip: context.l10n.mediaRefresh,
          icon: service.isRefreshing
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: palette.foreground,
                  ),
                )
              : Icon(
                  LucideIcons.refresh_cw,
                  color: palette.foreground,
                  size: 22,
                ),
        ),
      ],
    );
  }
}

class _NowPlaying extends StatelessWidget {
  const _NowPlaying({required this.service, required this.info});

  final MediaService service;
  final MediaInfo info;

  @override
  Widget build(BuildContext context) {
    final palette = _BannerColors.of(context);
    final title = info.title?.trim();
    final artist = info.artist?.trim();
    final album = info.album?.trim();

    final playingTitle = (title == null || title.isEmpty)
        ? context.l10n.mediaPlaying
        : title;
    final subtitle = <String?>[
      artist,
      album,
    ].where((value) => value != null && value.isNotEmpty).join(' · ');

    return Row(
      children: [
        _Cover(image: info.image),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                playingTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: palette.foreground,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle.isEmpty ? context.l10n.mediaOtherApp : subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: palette.foreground.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  _MediaButton(
                    icon: LucideIcons.skip_back,
                    label: context.l10n.mediaPrevious,
                    onPressed: service.previous,
                  ),
                  const SizedBox(width: 4),
                  _MediaButton(
                    icon: service.isPlaying
                        ? LucideIcons.pause
                        : LucideIcons.play,
                    label: service.isPlaying
                        ? context.l10n.mediaPause
                        : context.l10n.mediaPlay,
                    filled: true,
                    busy: service.isBusy,
                    onPressed: service.isBusy ? null : service.togglePlayback,
                  ),
                  const SizedBox(width: 4),
                  _MediaButton(
                    icon: LucideIcons.skip_forward,
                    label: context.l10n.mediaNext,
                    onPressed: service.next,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.image});

  final Uint8List? image;

  @override
  Widget build(BuildContext context) {
    final palette = _BannerColors.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 58,
        height: 58,
        color: palette.foreground.withValues(alpha: 0.16),
        child: image == null
            ? Icon(
                LucideIcons.music,
                color: palette.foreground.withValues(alpha: 0.7),
                size: 28,
              )
            : Image.memory(image!, fit: BoxFit.cover, gaplessPlayback: true),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final palette = _BannerColors.of(context);

    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: palette.foreground.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: palette.foreground, size: 22),
    );
  }
}

class _MediaButton extends StatelessWidget {
  const _MediaButton({
    required this.icon,
    required this.label,
    this.onPressed,
    this.filled = false,
    this.busy = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final palette = _BannerColors.of(context);
    final size = filled ? 36.0 : 30.0;
    final iconColor = filled ? palette.accent : palette.foreground;

    return Semantics(
      container: true,
      button: true,
      label: label,
      child: SizedBox(
        width: size,
        height: size,
        child: Material(
          color: filled ? palette.foreground : Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Center(
              child: busy
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: iconColor,
                      ),
                    )
                  : Icon(icon, size: filled ? 21 : 19, color: iconColor),
            ),
          ),
        ),
      ),
    );
  }
}

class _MediaMessage extends StatelessWidget {
  const _MediaMessage({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final palette = _BannerColors.of(context);

    return Row(
      children: [
        _IconBadge(icon: icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: palette.foreground,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.2,
                  color: palette.foreground.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PageIndicator extends StatelessWidget {
  const _PageIndicator({required this.page, required this.onSelected});

  final int page;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = _BannerColors.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var index = 0; index < 2; index++)
          Semantics(
            button: true,
            label: index == 0
                ? context.l10n.semanticsDay
                : context.l10n.semanticsMusic,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelected(index),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: page == index ? 16 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: palette.foreground.withValues(
                      alpha: page == index ? 0.95 : 0.4,
                    ),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
