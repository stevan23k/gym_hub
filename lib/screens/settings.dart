import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:gym_hub/constants.dart';
import 'package:gym_hub/ruta/app_transitions.dart';
import 'package:gym_hub/ruta/rutas.dart';
import 'package:gym_hub/services/auth_service.dart';
import 'package:gym_hub/themes.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _cerrando = false;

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
        const _AjusteTile(
          icon: LucideIcons.info,
          title: 'Gym Hub',
          subtitle: Version,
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
