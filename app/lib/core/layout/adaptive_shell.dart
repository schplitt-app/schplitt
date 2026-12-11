import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// From this width on, a navigation rail replaces the bottom bar.
const wideLayoutBreakpoint = 840.0;

/// Whether [context] is wide enough for side-by-side layouts.
bool isWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= wideLayoutBreakpoint;

/// The signed-in app's frame: a bottom navigation bar on phones, a
/// navigation rail on tablets and in landscape. On phones a page within a
/// tab, such as a group, takes the bar's space (tester feedback).
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({required this.shell, this.inPage = false, super.key});

  final StatefulNavigationShell shell;

  /// Whether a page within a tab is open, e.g. `/groups/<id>`.
  final bool inPage;

  /// Whether [location] is a page within a tab rather than a tab itself.
  static bool isPage(Uri location) => location.pathSegments.length > 1;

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
      // Slides away with the page coming in, rather than jumping.
      bottomNavigationBar: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => SizeTransition(
          sizeFactor: animation,
          alignment: Alignment.topCenter,
          child: child,
        ),
        child: inPage
            ? const SizedBox.shrink()
            : NavigationBar(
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
