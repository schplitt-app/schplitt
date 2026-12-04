---
name: flutter-tools
description: Analyse, format and test the Flutter app, run it on a device with hot reload and hot restart, and read its runtime errors, through the Flutter CLI instead of the dart MCP server. Use when working in `app/`; it also says when and how to turn on the dart MCP server for the widget inspector or Flutter Driver.
---

# Flutter tools

Everything runs from `app/`. Devices and emulators: see the `dev-stack`
skill.

## Checks

```sh
flutter pub get
dart format lib test            # the format hook does this for edited files
flutter analyze
flutter test                    # or a single file: flutter test test/<file>_test.dart
```

## Run with hot reload

Start the app in the background with a PID file and a log in the
scratchpad (`$S` below):

```sh
flutter run -d <device-id> --pid-file "$S/flutter.pid" > "$S/flutter.log" 2>&1
```

- **Hot reload** after changing Dart code: `kill -USR1 "$(cat "$S/flutter.pid")"`
- **Hot restart** after changing state shape, `main()` or initialisers:
  `kill -USR2 "$(cat "$S/flutter.pid")"`
- **Runtime errors and prints**: read the end of `$S/flutter.log`, e.g.
  `tail -n 50 "$S/flutter.log"`, or search it for `EXCEPTION CAUGHT`.
- **Stop**: `kill "$(cat "$S/flutter.pid")"`.

Native changes (Gradle, `AndroidManifest.xml`, plugins with native code)
need a new `flutter run`.

## When the dart MCP server is needed

For what the CLI cannot do: the widget inspector, Flutter Driver (tapping
through the running app) and live VM service queries. Turn it on for this
machine only, then restart the session so its tools load:

```sh
claude mcp add dart --scope local -- dart mcp-server
```

Remove it when that work is done: `claude mcp remove dart --scope local`.
