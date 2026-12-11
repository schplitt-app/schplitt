import 'dart:io';

import 'package:dio/dio.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/sync/receipt_files.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// Uploads the receipts picked on this device once the server knows their
/// expense (ADR 0006). An upload sent twice is harmless: the
/// server answers the same file under the same ID with the receipt it
/// stored before.
class ReceiptUploader {
  ReceiptUploader(this._api, this._files);

  final SchplittApi _api;
  final ReceiptFiles _files;

  /// Statuses the server answers the same upload with again: no right, the
  /// expense is gone, the ID is taken by another file, too large, not a
  /// receipt, or the expense is full.
  static const refusedForGood = {403, 404, 409, 413, 415, 422};

  /// Uploads what waits, oldest first, then deletes files nobody waits for.
  /// A lost connection or session ends it at once; other failures leave the
  /// upload for the next sync.
  Future<void> uploadAll(SyncStore store) async {
    for (final upload in await store.uploadsToSend()) {
      final file = await _files.upload(upload.id);
      final List<int> bytes;
      try {
        bytes = await file.readAsBytes();
      } on FileSystemException {
        // Gone with the app's files, or the user discarded it just now;
        // nothing left to send.
        await store.refuseUpload(upload.id, status: 0, code: 'file_missing');
        continue;
      }
      final ReceiptResponse receipt;
      try {
        final response = await _api.getReceiptsApi().uploadReceipt(
          groupId: upload.groupId,
          expenseId: upload.expenseId,
          receiptId: upload.id,
          body: MultipartFile.fromBytes(bytes),
          // The server checks the length before it reads the file.
          headers: {Headers.contentLengthHeader: bytes.length},
        );
        receipt = response.requireData;
      } on DioException catch (error) {
        final kind = apiFailureOf(error);
        if (kind == ApiFailure.offline || kind == ApiFailure.signedOut) {
          rethrow;
        }
        // An account waiting for approval (ADR 0004) may upload later.
        if (problemCodeOf(error) == 'account_pending') rethrow;
        final status = error.response?.statusCode;
        // Too many uploads this hour: all wait for a later sync, none is
        // lost, and the rest are not sent only to be refused as well.
        if (status == 429) break;
        if (status != null && refusedForGood.contains(status)) {
          await store.refuseUpload(
            upload.id,
            status: status,
            code: problemCodeOf(error),
          );
        }
        continue;
      }
      // Stored now, also if the user discarded it meanwhile; it shows as
      // a stored receipt they can delete.
      await store.uploaded(upload.groupId, receipt);
      await _keep(file, receipt.sha256);
    }
    await _files.sweep(await store.waitingUploadIds());
  }

  /// Moves the uploaded [file] into the cache under its hash, so showing
  /// the receipt needs no download; it may be gone already.
  Future<void> _keep(File file, String sha256) async {
    try {
      await file.rename((await _files.cached(sha256)).path);
    } on FileSystemException {
      return;
    } on FormatException {
      // Not a hash we would use as a name; the file is not needed.
      await file.delete();
    }
  }
}
