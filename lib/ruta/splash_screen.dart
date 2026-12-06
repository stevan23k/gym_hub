import 'package:flutter/material.dart';

/// Pantalla breve mientras Firebase restaura la sesión.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.fitness_center, size: 72, color: scheme.primary),
            const SizedBox(height: 20),
            CircularProgressIndicator(color: scheme.primary),
          ],
        ),
      ),
    );
  }
}
