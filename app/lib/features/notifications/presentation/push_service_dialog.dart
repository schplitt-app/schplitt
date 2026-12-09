import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/push/push_platform.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// What the user chose to deliver notifications: an app, or with `null`
/// the device's Google services.
typedef PushServiceChoice = ({PushService? app});

/// Lets the user choose what delivers the `foss` flavor's notifications
/// (ADR 0008). `null` if they closed it.
Future<PushServiceChoice?> choosePushService(
  BuildContext context,
  PushStatus status,
) {
  final l10n = AppLocalizations.of(context);
  return showDialog<PushServiceChoice>(
    context: context,
    builder: (context) {
      Widget option(
        String name,
        PushServiceChoice choice, {
        required bool chosen,
      }) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 24),
        title: Text(name),
        trailing: chosen ? const Icon(Icons.check) : null,
        selected: chosen,
        onTap: () => Navigator.of(context).pop(choice),
      );

      return SimpleDialog(
        title: Text(l10n.notificationsServiceTitle),
        children: [
          for (final app in status.services)
            option(app.name, (app: app), chosen: app.chosen),
          if (status.google != GooglePush.none)
            option(l10n.notificationsGoogleName, (
              app: null,
            ), chosen: status.google == GooglePush.used),
        ],
      );
    },
  );
}
