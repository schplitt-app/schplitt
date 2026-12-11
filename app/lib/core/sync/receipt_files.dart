import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// Where receipt files live on the device (ADR 0006): picked files wait
/// in the app's private files until they are uploaded; downloaded ones are
/// kept in the cache, which the system may empty.
class ReceiptFiles {
  ReceiptFiles({required this._uploads, required this._cache});

  /// The app's own directories, which no backup copies (ADR 0002).
  factory ReceiptFiles.device() => ReceiptFiles(
    uploads: () async => Directory(
      '${(await getApplicationSupportDirectory()).path}/receipt_uploads',
    ),
    cache: () async =>
        Directory('${(await getTemporaryDirectory()).path}/receipts'),
  );

  final Future<Directory> Function() _uploads;
  final Future<Directory> Function() _cache;

  /// The file of the upload [receiptId], which may not exist yet.
  Future<File> upload(String receiptId) async =>
      File('${(await _ensure(_uploads)).path}/$receiptId');

  /// The downloaded file with the content hash [sha256], which may not
  /// exist yet. Receipts never change, so the hash names them for good.
  /// Throws [FormatException] for anything but 64 hex digits: the hash
  /// comes from the server and must not lead out of the cache.
  Future<File> cached(String sha256) async {
    if (!_sha256.hasMatch(sha256)) {
      throw const FormatException('not a SHA-256 in hex');
    }
    return File('${(await _ensure(_cache)).path}/$sha256');
  }

  /// The server's thumbnail of the receipt with the content hash
  /// [sha256], which may not exist yet; as [cached].
  Future<File> cachedThumbnail(String sha256) async =>
      File('${(await cached(sha256)).path}.thumbnail.jpg');

  static final _sha256 = RegExp(r'^[0-9a-f]{64}$');

  /// How long a file may wait without an upload: a new expense's form
  /// holds picked files until it is saved.
  static const unclaimedFor = Duration(days: 1);

  /// Deletes upload files that no upload in [waiting] names and that are
  /// older than [unclaimedFor], e.g. after leaving a group or when the app
  /// ended with a new expense's form open.
  Future<void> sweep(Set<String> waiting, {DateTime? now}) async {
    final directory = await _uploads();
    if (!directory.existsSync()) return;
    final before = (now ?? DateTime.now()).subtract(unclaimedFor);
    await for (final entry in directory.list()) {
      final name = entry.uri.pathSegments.last;
      if (waiting.contains(name)) continue;
      if (entry.statSync().modified.isBefore(before)) await entry.delete();
    }
  }

  /// Deletes the receipt files on the device but the uploads in [keep],
  /// those of local groups (ADR 0007), for signing out or another user.
  /// Best effort: what stays is never shown to anyone and goes with the
  /// next sweep or when the system empties its cache.
  Future<void> clear({Set<String> keep = const {}}) async {
    try {
      final cache = await _cache();
      if (cache.existsSync()) await cache.delete(recursive: true);
    } on Object {
      // Best effort, see above.
    }
    try {
      final uploads = await _uploads();
      if (!uploads.existsSync()) return;
      await for (final entry in uploads.list()) {
        if (keep.contains(entry.uri.pathSegments.last)) continue;
        try {
          await entry.delete(recursive: true);
        } on Object {
          continue;
        }
      }
    } on Object {
      return;
    }
  }

  static Future<Directory> _ensure(
    Future<Directory> Function() directory,
  ) async => await (await directory()).create(recursive: true);
}

final receiptFilesProvider = Provider<ReceiptFiles>(
  (ref) => ReceiptFiles.device(),
);
