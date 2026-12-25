import 'package:flutter/material.dart';

import '../../widgets/layout/icon_badge.dart';

/// Leading icon of a settings switch, sized like the other settings rows.
class SettingsIcon extends StatelessWidget {
  const SettingsIcon(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) => IconBadge(
    icon: icon,
    color: Theme.of(context).colorScheme.primary,
    size: 40,
  );
}
