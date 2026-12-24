import 'dart:math' as math;

import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class AppBottomBar extends StatelessWidget {
  const AppBottomBar({super.key, required this.location});

  /// Current route path, used to mark the active tab.
  final String location;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tabs = [
      ('/home', l10n.homeTooltip, Icons.home_outlined, Icons.home),
      (
        '/calendar',
        l10n.calendarTooltip,
        Icons.calendar_month_outlined,
        Icons.calendar_month,
      ),
      (
        '/training',
        l10n.trainingTooltip,
        Icons.fitness_center_outlined,
        Icons.fitness_center,
      ),
      ('/log', l10n.logTooltip, Icons.edit_note_outlined, Icons.edit_note),
      ('/goals', l10n.goalsTooltip, Icons.flag_outlined, Icons.flag),
    ];
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: NavigationBar(
        selectedIndex: math.max(
          0,
          tabs.indexWhere((tab) => location.startsWith(tab.$1)),
        ),
        onDestinationSelected: (index) {
          HapticFeedback.selectionClick();
          context.go(tabs[index].$1);
        },
        destinations: [
          for (final (_, label, icon, selectedIcon) in tabs)
            NavigationDestination(
              label: label,
              icon: Icon(icon),
              selectedIcon: Icon(selectedIcon),
            ),
        ],
      ),
    );
  }
}
