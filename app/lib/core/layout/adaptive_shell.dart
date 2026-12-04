import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// From this width on, a navigation rail replaces the bottom bar.
const wideLayoutBreakpoint = 840.0;

/// Whether [context] is wide enough for side-by-side layouts.
bool isWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= wideLayoutBreakpoint;

/// The signed-in app's frame: a bottom navigation bar on phones, a
/// navigation rail on tablets and in landscape.
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  void _select(int index) =>
      shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context) => PopScope(
    // Back from another tab leads to the groups, as on Android's own
    // apps; only from there does it leave the app. Pages within a tab
    // close first, as their navigator handles back before this.
    canPop: shell.currentIndex == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _select(0);
    },
    child: _frame(context),
  );

  Widget _frame(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final destinations = [
      (Icons.groups_outlined, Icons.groups, l10n.navGroups),
      (Icons.person_outline, Icons.person, l10n.navAccount),
    ];

    if (isWide(context)) {
      return Scaffold(
        body: Row(
          children: [
            SafeArea(
              right: false,
              child: NavigationRail(
                selectedIndex: shell.currentIndex,
                onDestinationSelected: _select,
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final (icon, selected, label) in destinations)
                    NavigationRailDestination(
                      icon: Icon(icon),
                      selectedIcon: Icon(selected),
                      label: Text(label),
                    ),
                ],
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: shell),
          ],
        ),
      );
    }
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: _select,
        destinations: [
          for (final (icon, selected, label) in destinations)
            NavigationDestination(
              icon: Icon(icon),
              selectedIcon: Icon(selected),
              label: label,
            ),
        ],
      ),
    );
  }
}

/// Keeps content readable on wide screens.
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({required this.child, super.key});

  static const maxWidth = 720.0;

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}
