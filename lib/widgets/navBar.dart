import 'package:flutter/material.dart';
import 'package:gym_hub/ruta/app_tabs.dart';

class NavBar extends StatelessWidget {
  const NavBar({super.key, required this.currentIndex, required this.onTap});

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: onTap,
      backgroundColor: scheme.surface,
      selectedItemColor: scheme.primary,
      unselectedItemColor: scheme.onSurfaceVariant,
      items: [
        for (final tab in AppTab.values)
          BottomNavigationBarItem(icon: Icon(tab.icon), label: tab.label),
      ],
    );
  }
}
