import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

/// Where the centre Start log button leads: the log start flow, where a
/// training is chosen before a new log opens.
const startLogLocation = '/log';

class AppBottomBar extends StatelessWidget {
  const AppBottomBar({super.key, required this.location});

  /// Current route path, used to mark the active tab.
  final String location;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Index 2 is the centre Start log button: it is an action, not a tab.
    final tabs = <(String, String, IconData, IconData)?>[
      ('/home', l10n.homeTooltip, Icons.home_outlined, Icons.home),
      (
        '/calendar',
        l10n.calendarTooltip,
        Icons.calendar_month_outlined,
        Icons.calendar_month,
      ),
      null,
      (
        '/training',
        l10n.trainingTooltip,
        Icons.fitness_center_outlined,
        Icons.fitness_center,
      ),
      ('/log', l10n.logTooltip, Icons.edit_note_outlined, Icons.edit_note),
    ];
    // Pages without a tab (e.g. Goals) select the centre slot, which never
    // renders a selected state.
    final selected = tabs.indexWhere(
      (tab) => tab != null && location.startsWith(tab.$1),
    );
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: NavigationBar(
        selectedIndex: selected < 0 ? 2 : selected,
        onDestinationSelected: (index) {
          HapticFeedback.selectionClick();
          context.go(tabs[index]!.$1);
        },
        destinations: [
          for (final tab in tabs)
            if (tab == null)
              _StartLogButton(label: l10n.startLogTooltip)
            else
              NavigationDestination(
                label: tab.$2,
                icon: Icon(tab.$3),
                selectedIcon: Icon(tab.$4),
              ),
        ],
      ),
    );
  }
}

class _StartLogButton extends StatelessWidget {
  const _StartLogButton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    // Raised a little above the other items, as in the design. Kept inside
    // the bar's bounds so the whole circle stays tappable.
    return Center(
      child: Transform.translate(
        offset: const Offset(0, -8),
        child: IconButton.filled(
          tooltip: label,
          iconSize: 28,
          constraints: const BoxConstraints.tightFor(width: 64, height: 64),
          onPressed: () {
            HapticFeedback.mediumImpact();
            context.go(startLogLocation);
          },
          icon: const Icon(Icons.add),
        ),
      ),
    );
  }
}
