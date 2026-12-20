import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// A page outside the tabs, such as the sign-in. These replace the page
/// before them, so nothing lies below for back to return to: [up] says
/// where back leads instead (`upFrom`). The arrow in the bar does the same,
/// as iOS has no back button.
class UpPage extends StatelessWidget {
  const UpPage({
    required this.up,
    required this.body,
    this.title,
    this.onUp,
    this.busy = false,
    super.key,
  });

  /// `null` on the top level: back leaves the app, with Android's preview
  /// of that, and there is no arrow.
  final String? up;

  /// Called before going up, to clean up.
  final VoidCallback? onUp;

  /// A sign-in runs: it would go on without the page and end on another,
  /// so going up waits for it, like the page's buttons.
  final bool busy;

  final Widget? title;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final up = this.up;
    void goUp() {
      onUp?.call();
      context.go(up!);
    }

    return PopScope(
      canPop: up == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) goUp();
      },
      child: Scaffold(
        appBar: up == null && title == null
            ? null
            : AppBar(
                leading: up == null
                    ? null
                    : _UpButton(onPressed: busy ? null : goUp),
                title: title,
              ),
        body: body,
      ),
    );
  }
}

/// The platform's back arrow. Unlike [BackButton], which then pops by
/// itself, it is off without [onPressed].
class _UpButton extends StatelessWidget {
  const _UpButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    icon: const BackButtonIcon(),
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    onPressed: onPressed,
  );
}
