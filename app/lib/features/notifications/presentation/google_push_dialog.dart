import 'package:material_ui/material_ui.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Asks whether the `foss` flavor may receive notifications through the
/// device's Google services (ADR 0008). Closing it means no. [hasApp] says
/// whether an app such as ntfy could deliver them instead.
Future<bool> askGooglePush(BuildContext context, {bool hasApp = false}) async {
  final l10n = AppLocalizations.of(context);
  final agreed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.googlePushTitle),
      content: SingleChildScrollView(
        child: Text(hasApp ? l10n.googlePushBodyInstead : l10n.googlePushBody),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.googlePushDecline),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.googlePushUse),
        ),
      ],
    ),
  );
  return agreed ?? false;
}
