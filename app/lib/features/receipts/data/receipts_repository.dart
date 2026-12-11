import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/receipt_files.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/receipts/domain/receipt_rules.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// Why a picked file cannot become a receipt.
enum ReceiptProblem { notAReceipt, tooLarge }

class ReceiptProblemException implements Exception {
  const ReceiptProblemException(this.problem);

  final ReceiptProblem problem;
}

/// The server sent another file than the receipt's hash names, or a hash
/// that is none.
class ReceiptDownloadException implements Exception {
  const ReceiptDownloadException();
}

/// A picked file, ready to upload: in the upload directory under [id].
class PreparedReceipt {
  const PreparedReceipt({
    required this.id,
    required this.mediaType,
    required this.size,
  });

  final String id;
  final String mediaType;
  final int size;

  bool get isPdf => mediaType == 'application/pdf';
}

/// A receipt as the expense form shows it.
sealed class ReceiptItem {
  const ReceiptItem();

  String get id;
  String get mediaType;
  int get size;
  bool get isPdf => mediaType == 'application/pdf';
}

/// Stored on the server; its file is downloaded when shown.
class StoredReceipt extends ReceiptItem {
  const StoredReceipt(this.row);

  final ReceiptRow row;

  @override
  String get id => row.id;
  @override
  String get mediaType => row.mediaType;
  @override
  int get size => row.size;
}

/// Picked here and not uploaded yet; [refused] once the server will never
/// take it.
class WaitingReceipt extends ReceiptItem {
  const WaitingReceipt(this.row);

  final ReceiptUploadRow row;

  @override
  String get id => row.id;
  @override
  String get mediaType => row.mediaType;
  @override
  int get size => row.size;
  bool get refused => row.refusedStatus != null;
}

/// Makes a photo smaller as JPEG without its metadata; `false` if it cannot
/// be read. Tests replace it.
typedef PhotoCompressor = Future<bool> Function(String from, String to);

Future<bool> _compressPhoto(String from, String to) async {
  // The package wants a JPEG's name to end in .jpg.
  final jpeg = '$to.jpg';
  try {
    // Drops EXIF, with the place the photo was taken (keepExif is off by
    // default); turning the pixels keeps the photo upright without the
    // orientation tag (autoCorrectionAngle, on by default).
    final result = await FlutterImageCompress.compressAndGetFile(
      from,
      jpeg,
      // The package's default width happens to be the same; the limit is
      // ours, so it is spelled out.
      // ignore: avoid_redundant_argument_values
      minWidth: photoShortEdge,
      minHeight: photoShortEdge,
      quality: photoQuality,
    );
    if (result == null) return false;
    await File(jpeg).rename(to);
    return true;
  } on Object {
    // Whatever the platform cannot decode is no photo for us.
    final leftover = File(jpeg);
    if (leftover.existsSync()) await leftover.delete();
    return false;
  }
}

/// Receipts of expenses (ADR 0006): picked files wait in an
/// upload queue that syncing works off; deleting works offline.
class ReceiptsRepository {
  ReceiptsRepository(
    this._db,
    this._store,
    this._api,
    this._files, {
    this._compress = _compressPhoto,
  });

  final AppDatabase _db;
  final SyncStore _store;

  /// Only downloading needs the server, so the client is fetched then.
  final SchplittApi Function() _api;
  final ReceiptFiles _files;
  final PhotoCompressor _compress;

  /// The expense's receipts: stored ones first, then those waiting, each
  /// oldest first; again after every change to either.
  Stream<List<ReceiptItem>> watch(String expenseId) async* {
    yield await _load(expenseId);
    await for (final _ in _db.tableUpdates(
      TableUpdateQuery.onAllTables([_db.receipts, _db.receiptUploads]),
    )) {
      yield await _load(expenseId);
    }
  }

  Future<List<ReceiptItem>> _load(String expenseId) async {
    final stored =
        await (_db.select(_db.receipts)
              ..where((r) => r.expenseId.equals(expenseId))
              ..orderBy([(r) => OrderingTerm.asc(r.id)]))
            .get();
    final waiting =
        await (_db.select(_db.receiptUploads)
              ..where((u) => u.expenseId.equals(expenseId))
              ..orderBy([(u) => OrderingTerm.asc(u.createdAt)]))
            .get();
    return [
      ...stored.map(StoredReceipt.new),
      ...waiting.map(WaitingReceipt.new),
    ];
  }

  /// The server's limits as the last sync stored them.
  Stream<ReceiptLimits> watchLimits() => _db.select(_db.meta).watch().map((
    rows,
  ) {
    final values = {for (final row in rows) row.key: int.tryParse(row.value)};
    return ReceiptLimits(
      maxBytes: values[SyncStore.receiptMaxBytesKey] ?? receiptMaxBytes,
      perExpense: values[SyncStore.receiptsPerExpenseKey] ?? receiptsPerExpense,
    );
  });

  /// Makes [source] ready to upload under a new ID: photos become a
  /// smaller JPEG without metadata, PDFs are copied. Throws
  /// [ReceiptProblemException] for anything else and for files that stay
  /// larger than [maxBytes]; a PDF the picker says is too large is refused
  /// before it is copied.
  Future<PreparedReceipt> prepare(
    XFile source, {
    int maxBytes = receiptMaxBytes,
  }) async {
    // Only the name or type, not the content: some pickers hand over a
    // stream that can be read once, for the copy below.
    final pdf =
        source.mimeType == 'application/pdf' ||
        source.name.toLowerCase().endsWith('.pdf');
    if (pdf && (await _lengthOf(source) ?? 0) > maxBytes) {
      throw const ReceiptProblemException(ReceiptProblem.tooLarge);
    }
    return await _prepare(source, maxBytes);
  }

  /// The size of [source] if the picker knows it; `null` for a stream,
  /// which the copy then measures.
  static Future<int?> _lengthOf(XFile source) async {
    try {
      return await source.length();
    } on Exception {
      return null;
    }
  }

  static Future<List<int>> _head(Stream<List<int>> bytes) =>
      bytes.fold<List<int>>([], (head, chunk) => head..addAll(chunk));

  Future<PreparedReceipt> _prepare(XFile source, int maxBytes) async {
    final id = newId();
    final target = await _files.upload(id);
    // Copied first: pickers may hand over content the app can only read
    // as a stream, not as a path.
    final original = File('${target.path}.in');
    try {
      final sink = original.openWrite();
      try {
        await sink.addStream(source.openRead());
      } finally {
        await sink.close();
      }
      final kind = receiptKindOf(await _head(original.openRead(0, 12)));
      switch (kind) {
        case null:
          throw const ReceiptProblemException(ReceiptProblem.notAReceipt);
        case ReceiptKind.pdf:
          await original.rename(target.path);
        case ReceiptKind.photo:
          if (!await _compress(original.path, target.path)) {
            throw const ReceiptProblemException(ReceiptProblem.notAReceipt);
          }
      }
      final size = await target.length();
      if (size > maxBytes) {
        throw const ReceiptProblemException(ReceiptProblem.tooLarge);
      }
      return PreparedReceipt(
        id: id,
        mediaType: kind == ReceiptKind.pdf ? 'application/pdf' : 'image/jpeg',
        size: size,
      );
    } on Object {
      if (target.existsSync()) await target.delete();
      rethrow;
    } finally {
      if (original.existsSync()) await original.delete();
    }
  }

  /// Queues [receipts] for upload to the expense [expenseId] of [group];
  /// the next sync sends them once the server knows the expense.
  Future<void> add(
    GroupRow group,
    String expenseId,
    Iterable<PreparedReceipt> receipts,
  ) async {
    if (receipts.isEmpty) return;
    await _db.batch((batch) {
      batch.insertAll(_db.receiptUploads, [
        for (final receipt in receipts)
          ReceiptUploadsCompanion.insert(
            id: receipt.id,
            groupId: group.id,
            expenseId: expenseId,
            mediaType: receipt.mediaType,
            size: receipt.size,
            createdAt: DateTime.now(),
          ),
      ]);
    });
  }

  /// Deletes the files of [receipts] that were prepared but never queued,
  /// e.g. for a new expense that was not saved.
  Future<void> forget(Iterable<PreparedReceipt> receipts) async {
    for (final receipt in receipts) {
      final file = await _files.upload(receipt.id);
      if (file.existsSync()) await file.delete();
    }
  }

  /// Drops a picked file that is not uploaded, or that the server refused.
  Future<void> discard(String receiptId) async {
    await (_db.delete(
      _db.receiptUploads,
    )..where((u) => u.id.equals(receiptId))).go();
    final file = await _files.upload(receiptId);
    if (file.existsSync()) await file.delete();
  }

  /// Deletes a stored receipt; works offline (ADR 0006).
  Future<void> delete(GroupRow group, ReceiptRow receipt) =>
      _db.transaction(() async {
        await _store.enqueue(
          Mutation.deleteReceipt(
            groupId: group.id,
            expenseId: receipt.expenseId,
            receiptId: receipt.id,
            version: receipt.version,
          ),
        );
        await (_db.delete(
          _db.receipts,
        )..where((r) => r.id.equals(receipt.id))).go();
      });

  /// The file of [item]: a waiting one from the upload queue, a stored one
  /// from the cache or else downloaded. Needs a connection for stored
  /// receipts not shown before.
  Future<File> file(GroupRow group, ReceiptItem item) async {
    switch (item) {
      case WaitingReceipt():
        return await _files.upload(item.id);
      case StoredReceipt(:final row):
        final File cached;
        try {
          cached = await _files.cached(row.sha256);
        } on FormatException {
          throw const ReceiptDownloadException();
        }
        if (cached.existsSync()) return cached;
        final response = await _api().getReceiptsApi().getReceipt(
          groupId: group.id,
          expenseId: row.expenseId,
          receiptId: row.id,
        );
        final bytes = response.requireData;
        if (sha256.convert(bytes).toString() != row.sha256) {
          throw const ReceiptDownloadException();
        }
        return await _keep(cached, bytes);
    }
  }

  /// A small picture of the photo [item] for its tile: the file if it is
  /// on the device already, else the server's thumbnail, kept in the
  /// cache. Receipts without one (HEIC, or a server before 0.1.0-rc.10)
  /// fall back to the whole [file].
  Future<File> thumbnail(GroupRow group, ReceiptItem item) async {
    if (item is! StoredReceipt) return await file(group, item);
    final row = item.row;
    final File cached;
    final File thumbnail;
    try {
      cached = await _files.cached(row.sha256);
      thumbnail = await _files.cachedThumbnail(row.sha256);
    } on FormatException {
      throw const ReceiptDownloadException();
    }
    if (cached.existsSync()) return cached;
    if (thumbnail.existsSync()) return thumbnail;
    final Response<Uint8List> response;
    try {
      response = await _api().getReceiptsApi().getReceiptThumbnail(
        groupId: group.id,
        expenseId: row.expenseId,
        receiptId: row.id,
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return await file(group, item);
      rethrow;
    }
    return await _keep(thumbnail, response.requireData);
  }

  /// Writes [bytes] aside first, under a name of its own for each
  /// download, so the cache never holds a file still being written.
  Future<File> _keep(File target, List<int> bytes) async {
    final partial = File('${target.path}.${newId()}.part');
    await partial.writeAsBytes(bytes, flush: true);
    return await partial.rename(target.path);
  }
}

final receiptsRepositoryProvider = Provider<ReceiptsRepository>(
  (ref) => ReceiptsRepository(
    ref.watch(databaseProvider),
    ref.watch(syncStoreProvider),
    () => ref.read(apiProvider),
    ref.watch(receiptFilesProvider),
  ),
);

/// The receipts of an expense, as the form shows them.
final StreamProviderFamily<List<ReceiptItem>, String> receiptsProvider =
    StreamProvider.autoDispose.family(
      (ref, expenseId) =>
          ref.watch(receiptsRepositoryProvider).watch(expenseId),
    );

/// The server's limits for receipts, as the last sync stored them.
final receiptLimitsProvider = StreamProvider<ReceiptLimits>(
  (ref) => ref.watch(receiptsRepositoryProvider).watchLimits(),
);
