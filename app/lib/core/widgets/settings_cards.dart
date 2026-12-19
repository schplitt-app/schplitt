import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';

/// One topic of a settings page: a card with what is set now, which opens
/// the topic's page or does what it says.
class SettingsCard extends StatelessWidget {
  const SettingsCard({
    required this.icon,
    required this.title,
    this.summary,
    this.onTap,
    this.opensPage = true,
    this.danger = false,
    super.key,
  });

  final IconData icon;
  final String title;

  /// What is set now, or what the topic is for.
  final String? summary;
  final VoidCallback? onTap;

  /// Whether a tap leads to a page of its own, shown by an arrow.
  final bool opensPage;

  /// Leaves or deletes something.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = danger ? theme.colorScheme.error : null;
    return SettingsFrame(
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(color: color),
        ),
        subtitle: switch (summary) {
          final summary? => Text(summary),
          null => null,
        },
        trailing: opensPage ? const Icon(Icons.chevron_right) : null,
        onTap: onTap,
      ),
    );
  }
}

/// The card around a setting that needs no page, such as a single switch.
class SettingsFrame extends StatelessWidget {
  const SettingsFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}

/// Sets what ends something apart from the topics above.
class SettingsDivider extends StatelessWidget {
  const SettingsDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      const Padding(padding: EdgeInsets.only(bottom: 12), child: Divider());
}

/// The page of one topic, whose settings apply at once.
class SettingsTopicPage extends StatelessWidget {
  const SettingsTopicPage({
    required this.title,
    required this.children,
    this.hint,
    super.key,
  });

  final String title;
  final String? hint;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        top: false,
        child: ReadableWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
            children: [
              if (hint case final hint?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    hint,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the page of a topic, over the navigation bar if there is one.
Future<T?> openSettingsPage<T>(BuildContext context, Widget page) =>
    Navigator.of(
      context,
      rootNavigator: true,
    ).push<T>(MaterialPageRoute<T>(builder: (_) => page));
