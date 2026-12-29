import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:gym_hub/constants.dart';
import 'package:gym_hub/ruta/app_transitions.dart';
import 'package:gym_hub/ruta/rutas.dart';
import 'package:gym_hub/services/auth_service.dart';
import 'package:gym_hub/services/update_service.dart';
import 'package:gym_hub/themes.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _cerrando = false;
  bool _buscandoActualizacion = false;

  Future<void> _cerrarSesion() async {
    final scheme = Theme.of(context).colorScheme;

    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(LucideIcons.log_out, color: scheme.error),
        title: const Text('¿Cerrar sesión?'),
        content: const Text(
          'Vas a salir de tu cuenta en este dispositivo. Tu rutina y tu '
          'progreso quedan guardados.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );

    if (confirmado != true || !mounted) return;

    setState(() => _cerrando = true);
    try {
      await AuthService.cerrarSesion();
    } finally {
      if (mounted) setState(() => _cerrando = false);
    }
  }

  Future<void> _buscarActualizacion() async {
    setState(() => _buscandoActualizacion = true);
    try {
      final update = await UpdateService.checkForUpdate();
      if (!mounted) return;
      if (update == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ya tienes la última versión.')),
        );
        return;
      }
      await _mostrarDialogoActualizacion(update);
    } finally {
      if (mounted) setState(() => _buscandoActualizacion = false);
    }
  }

  Future<void> _mostrarDialogoActualizacion(UpdateInfo update) async {
    final scheme = Theme.of(context).colorScheme;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          title: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.system_update_rounded,
                  color: scheme.onPrimaryContainer,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Nueva versión disponible',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  update.latestVersion,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Novedades',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      update.notes.isEmpty
                          ? 'Hay una nueva versión lista para descargar.'
                          : update.notes,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Más tarde'),
            ),
            FilledButton.icon(
              onPressed: () async {
                final uri = Uri.parse(update.url);
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('Ver actualización'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = AuthService.usuario?.email ?? 'Cuenta sin correo';
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, kDockClearance),
      children: [
        // User
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(LucideIcons.user, color: scheme.primary, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sesión iniciada',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      email,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Cuenta
        const SizedBox(height: 24),
        _SectionTitle('Cuenta'),
        const SizedBox(height: 10),
        _AjusteTile(
          icon: LucideIcons.log_out,
          title: 'Cerrar sesión',
          subtitle: _cerrando
              ? 'Cerrando sesión...'
              : 'Salir de esta cuenta en el dispositivo',
          onTap: _cerrando ? null : _cerrarSesion,
        ),

        // Preferencias
        const SizedBox(height: 24),
        _SectionTitle('Preferencias'),
        const SizedBox(height: 10),
        ValueListenableBuilder<AppThemeOption>(
          valueListenable: themeController,
          builder: (context, option, _) {
            return _AjusteTile(
              icon: LucideIcons.brush,
              title: 'Aspecto',
              subtitle: '${option.label} · ${option.description}',
              onTapWithContext: (tileContext) => pushContainerTransform<void>(
                tileContext,
                Rutas.apariencia,
                borderRadius: BorderRadius.circular(18),
                color: scheme.surface,
                borderColor: scheme.outlineVariant,
                borderWidth: 1,
              ),
            );
          },
        ),

        // Acerca de
        const SizedBox(height: 24),
        _SectionTitle('Acerca de'),
        const SizedBox(height: 10),
        _AjusteTile(
          icon: LucideIcons.download,
          title: 'Buscar actualizaciones',
          subtitle: 'Comprueba si hay una nueva versión disponible',
          onTap: _buscandoActualizacion ? null : _buscarActualizacion,
        ),
        const SizedBox(height: 10),
        const _AjusteTile(
          icon: LucideIcons.info,
          title: 'Pulse',
          subtitle: appVersion,
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Text(
      title,
      style: theme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.bold,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _AjusteTile extends StatelessWidget {
  const _AjusteTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.onTapWithContext,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final void Function(BuildContext tileContext)? onTapWithContext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = onTap != null || onTapWithContext != null;

    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: Builder(
        builder: (tileContext) => InkWell(
          onTap: onTapWithContext != null
              ? () => onTapWithContext!(tileContext)
              : onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              children: [
                Icon(icon, color: scheme.primary, size: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (enabled)
                  Icon(LucideIcons.chevron_right, color: scheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
