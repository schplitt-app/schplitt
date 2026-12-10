// Fails when a package the app ships with has a licence outside the allow
// list, or when Firebase comes in through a Dart package. The app is AGPL
// (ADR 0001), and the foss flavor, which F-Droid builds, must stay free of
// Google code: Firebase reaches the play flavor only as a Gradle dependency
// (ADR 0008). The server is checked by cargo-deny, the web app by
// web/scripts/check-licenses.js, with the same allow list.
//
// pub has no licence field, so the licence is told from the text of each
// package's LICENSE file in the pub cache. A text the script does not know
// fails the check; name the package in `knownLicences` after reading it.
//
// Usage, after `flutter pub get`:
//   flutter pub deps --json | dart run tool/check_licenses.dart

import 'dart:convert';
import 'dart:io';

const allowed = {
  '0BSD',
  'Apache-2.0',
  'BSD-2-Clause',
  'BSD-3-Clause',
  'CC0-1.0',
  'ISC',
  'MIT',
  'MPL-2.0',
  'OFL-1.1',
  'Unlicense',
  'Zlib',
};

/// Packages whose LICENSE file the patterns below cannot tell, by name,
/// with the licence a person read in it.
const knownLicences = <String, String>{};

/// Packages that would bring Google's Firebase code into every flavor.
final forbidden = RegExp('^(firebase_|cloud_firestore|google_mobile_ads)');

/// Recognises a licence by phrases its text always contains. Order
/// matters: BSD-3-Clause is BSD-2-Clause with a further clause.
String? licenceOf(String text) {
  final t = text.replaceAll(RegExp(r'\s+'), ' ');
  bool has(String phrase) => t.contains(phrase);
  if (has('GNU GENERAL PUBLIC LICENSE') ||
      has('GNU LESSER GENERAL PUBLIC LICENSE') ||
      has('GNU AFFERO GENERAL PUBLIC LICENSE')) {
    return 'GPL-family';
  }
  if (has('Apache License') && has('Version 2.0')) return 'Apache-2.0';
  if (has('Mozilla Public License Version 2.0') ||
      has('Mozilla Public License, version 2.0') ||
      has('Mozilla Public License, v. 2.0')) {
    return 'MPL-2.0';
  }
  if (has('Permission is hereby granted, free of charge')) return 'MIT';
  if (has('Redistribution and use in source and binary forms')) {
    return has('Neither the name') ||
            has('may be used to endorse or promote') ||
            has('may not be used to endorse or promote')
        ? 'BSD-3-Clause'
        : 'BSD-2-Clause';
  }
  if (has(
    'Permission to use, copy, modify, and/or distribute this software '
    'for any purpose with or without fee is hereby granted',
  )) {
    return has('THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS') &&
            !has('provided that the above copyright notice')
        ? '0BSD'
        : 'ISC';
  }
  if (has(
    'This is free and unencumbered software released into the public '
    'domain',
  )) {
    return 'Unlicense';
  }
  if (has('CC0 1.0 Universal')) return 'CC0-1.0';
  if (has('SIL OPEN FONT LICENSE')) return 'OFL-1.1';
  if (has(
    "This software is provided 'as-is', without any express or implied "
    'warranty',
  )) {
    return 'Zlib';
  }
  return null;
}

Future<void> main() async {
  final deps = jsonDecode(await stdin.transform(utf8.decoder).join()) as Map;
  final packages = {
    for (final p in (deps['packages'] as List).cast<Map<String, dynamic>>())
      p['name'] as String: p,
  };
  final root = packages.values.firstWhere((p) => p['kind'] == 'root');

  // What ships: the root's dependencies and theirs, not dev dependencies.
  final shipped = <String>{};
  final queue = [...(root['directDependencies'] as List).cast<String>()];
  while (queue.isNotEmpty) {
    final name = queue.removeLast();
    if (!shipped.add(name)) continue;
    queue.addAll((packages[name]!['dependencies'] as List).cast<String>());
  }

  final config = jsonDecode(
    File('.dart_tool/package_config.json').readAsStringSync(),
  ) as Map;
  final configFile = Uri.file(
    File('.dart_tool/package_config.json').absolute.path,
  );
  final roots = {
    for (final p in (config['packages'] as List).cast<Map<String, dynamic>>())
      p['name'] as String: configFile.resolve(p['rootUri'] as String),
  };

  final problems = <String>[];
  final counts = <String, int>{};
  for (final name in shipped.toList()..sort()) {
    final package = packages[name]!;
    if (forbidden.hasMatch(name)) {
      problems.add('$name: Firebase must not be a Dart dependency');
      continue;
    }
    // The Flutter SDK's own packages (BSD-3-Clause), and this
    // repository's API client (AGPL, like the app).
    if (package['source'] == 'sdk' || package['source'] == 'path') continue;
    final dir = Directory.fromUri(roots[name]!);
    final files =
        dir
            .listSync()
            .whereType<File>()
            .where(
              (f) => RegExp(
                '^(LICEN[CS]E|COPYING)',
                caseSensitive: false,
              ).hasMatch(f.uri.pathSegments.last),
            )
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    // Every licence file counts: a package may ship several.
    final licences = knownLicences.containsKey(name)
        ? [knownLicences[name]]
        : [for (final file in files) licenceOf(file.readAsStringSync())];
    final version = package['version'];
    if (licences.isEmpty || licences.contains(null)) {
      problems.add(
        '$name $version: licence not recognised; read it and add it to '
        'knownLicences',
      );
    } else if (licences.any((licence) => !allowed.contains(licence))) {
      problems.add('$name $version: ${licences.join(', ')}');
    } else {
      final licence = licences.first!;
      counts.update(licence, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  if (problems.isNotEmpty) {
    stderr
      ..writeln(problems.join('\n'))
      ..writeln('See app/tool/check_licenses.dart.');
    exit(1);
  }
  final summary = counts.entries.map((e) => '${e.key} ${e.value}').join(', ');
  stdout.writeln('${shipped.length} packages, all allowed: $summary.');
}
