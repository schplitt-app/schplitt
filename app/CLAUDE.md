# App (Flutter)

- Targets: Android and iOS, phones and tablets. Layouts adapt at ~840 dp
  (navigation rail / split view).
- Feature-first: `lib/features/<feature>/{data,domain,presentation}`, shared
  code in `lib/core/` (`db`, `sync`, `api`).
- Drift (SQLite) is the single source of truth for the UI; the sync service
  pushes the outbox and pulls changes (ADR 0007). Exceptions read the
  server directly and need a connection: open invites (ADR 0004), the
  activity log (ADR 0006) and payment details (ADR 0011), which are never
  stored on the device.
- Forms, dialogs, sheets and pages opened from a page open on the root
  navigator. A route nested in a tab (`StatefulShellRoute`, e.g.
  `/groups/<id>`) wraps its page in `PageInTab` (`core/layout`): it is the
  top of its tab's navigator, so Android's predictive back gesture would
  otherwise close it unseen behind whatever covers it.
- Flavors: `play` (FCM) and `foss` (no Google services), see ADR 0008.
- Analysis, tests, running the app and hot reload: skill `flutter-tools`
  (CLI). It also says how to turn on the `dart` MCP server for a session
  that needs the widget inspector or Flutter Driver.
- iOS builds need macOS; on Linux only `flutter analyze`/`flutter test` and
  Android builds are possible.
