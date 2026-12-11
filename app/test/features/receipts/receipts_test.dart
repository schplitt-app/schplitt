import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/receipt_files.dart';
import 'package:schplitt/core/sync/receipt_uploader.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/receipts/data/receipts_repository.dart';
import 'package:schplitt/features/receipts/domain/receipt_rules.dart';
import 'package:schplitt_api/schplitt_api.dart' show ReceiptLimitsResponse;

import '../../helpers/fake_http.dart';
import '../../helpers/sync_fixtures.dart';

final String pizza = uuid(10);

/// A JPEG's first bytes; the fake compressor never decodes it.
final List<int> jpeg = [0xFF, 0xD8, 0xFF, 0xE0, ...List.filled(20, 0)];
final List<int> pdf = utf8.encode('%PDF-1.7\n%…');

void main() {
  late AppDatabase db;
  late SyncStore store;
  late Directory root;
  late ReceiptFiles files;
  late List<(String, String)> compressed;

  setUp(() async {
    db = memoryDatabase();
    store = SyncStore(db);
    await store.applyPull(
      pullOf(pullJson(expenses: [expenseJson(pizza)], complete: true)),
    );
    root = Directory.systemTemp.createTempSync('receipts');
    files = ReceiptFiles(
      uploads: () async => Directory('${root.path}/uploads'),
      cache: () async => Directory('${root.path}/cache'),
    );
    compressed = [];
  });
  tearDown(() async {
    await db.close();
    root.deleteSync(recursive: true);
  });

  ReceiptsRepository repositoryWith(
    FakeHttp http, {
    int compressedSize = 300,
  }) => ReceiptsRepository(
    db,
    store,
    () => fakeApi(http),
    files,
    compress: (from, to) async {
      compressed.add((from, to));
      await File(to).writeAsBytes(List.filled(compressedSize, 1));
      return true;
    },
  );

  Future<XFile> picked(List<int> bytes, [String name = 'picked']) async {
    final file = File('${root.path}/$name')..writeAsBytesSync(bytes);
    return XFile(file.path);
  }

  Future<GroupRow> rom() => db.select(db.groups).getSingle();
  final noServer = FakeHttp((_) => throw StateError('no request expected'));

  group('preparing', () {
    test('makes photos smaller and copies PDFs as they are', () async {
      final repository = repositoryWith(noServer);

      final photo = await repository.prepare(await picked(jpeg, 'a.jpg'));
      final document = await repository.prepare(await picked(pdf, 'b.pdf'));

      expect(photo.mediaType, 'image/jpeg');
      expect(photo.size, 300);
      expect(compressed, hasLength(1));
      expect(document.mediaType, 'application/pdf');
      expect(await (await files.upload(document.id)).readAsBytes(), pdf);
      // Only the prepared files stay.
      expect(
        Directory('${root.path}/uploads')
            .listSync()
            .map((f) => f.uri.pathSegments.last),
        unorderedEquals([photo.id, document.id]),
      );
    });

    test('refuses what is no receipt and what stays too large', () async {
      await expectLater(
        repositoryWith(noServer).prepare(await picked(utf8.encode('<html>'))),
        throwsA(
          isA<ReceiptProblemException>().having(
            (e) => e.problem,
            'problem',
            ReceiptProblem.notAReceipt,
          ),
        ),
      );
      await expectLater(
        repositoryWith(
          noServer,
          compressedSize: receiptMaxBytes + 1,
        ).prepare(await picked(jpeg)),
        throwsA(
          isA<ReceiptProblemException>().having(
            (e) => e.problem,
            'problem',
            ReceiptProblem.tooLarge,
          ),
        ),
      );
      expect(Directory('${root.path}/uploads').listSync(), isEmpty);
    });

    test("refuses a PDF over the server's limit before copying it", () async {
      await expectLater(
        repositoryWith(
          noServer,
        ).prepare(await picked(pdf, 'Rechnung.PDF'), maxBytes: pdf.length - 1),
        throwsA(
          isA<ReceiptProblemException>().having(
            (e) => e.problem,
            'problem',
            ReceiptProblem.tooLarge,
          ),
        ),
      );
      expect(Directory('${root.path}/uploads').existsSync(), isFalse);
    });
  });

  test('limits come from the last sync, else the defaults', () async {
    final repository = repositoryWith(noServer);
    expect(await repository.watchLimits().first, const ReceiptLimits());

    await store.replaceReceiptLimits(
      ReceiptLimitsResponse(
        (b) => b
          ..maxBytes = 5000000
          ..maxPerExpense = 4,
      ),
    );

    expect(
      await repository.watchLimits().first,
      const ReceiptLimits(maxBytes: 5000000, perExpense: 4),
    );
  });

  test('queued receipts show with the stored ones', () async {
    await store.applyPull(
      pullOf(
        pullJson(
          expenses: [expenseJson(pizza)],
          receipts: [receiptJson(uuid(30), pizza)],
        ),
      ),
    );
    final repository = repositoryWith(noServer);
    final prepared = await repository.prepare(await picked(pdf));

    await repository.add(await rom(), pizza, [prepared]);

    final items = await repository.watch(pizza).first;
    expect(items, hasLength(2));
    expect(items.first, isA<StoredReceipt>());
    expect(items.last, isA<WaitingReceipt>());
    expect(items.last.isPdf, isTrue);
  });

  test('deleting a stored receipt works offline', () async {
    await store.applyPull(
      pullOf(
        pullJson(
          expenses: [expenseJson(pizza)],
          receipts: [receiptJson(uuid(30), pizza)],
        ),
      ),
    );
    final row = await db.select(db.receipts).getSingle();

    await repositoryWith(noServer).delete(await rom(), row);

    expect(await db.select(db.receipts).get(), isEmpty);
    final queued = Mutation.fromJson((await store.nextBatch(10)).single.body);
    expect(queued.type, MutationType.deleteReceipt);
    expect(queued.body['expenseId'], pizza);
  });

  test(
    'a stored receipt is downloaded once, then read from the cache',
    () async {
      await store.applyPull(
        pullOf(
          pullJson(
            expenses: [expenseJson(pizza)],
            receipts: [
              receiptJson(
                uuid(30),
                pizza,
                sha256: sha256.convert(jpeg).toString(),
              ),
            ],
          ),
        ),
      );
      final http = FakeHttp(
        (_) => ResponseBody.fromBytes(
          jpeg,
          200,
          headers: {
            Headers.contentTypeHeader: ['image/jpeg'],
          },
        ),
      );
      final repository = repositoryWith(http);
      final item = (await repository.watch(pizza).first).single;

      final first = await repository.file(await rom(), item);
      final second = await repository.file(await rom(), item);

      expect(await first.readAsBytes(), jpeg);
      expect(second.path, first.path);
      expect(http.requests, hasLength(1));
      expect(
        http.requests.single.path,
        '/api/v1/groups/$groupId/expenses/$pizza/receipts/${uuid(30)}',
      );
    },
  );

  group('thumbnails', () {
    Future<ReceiptItem> storedPhoto() async {
      await store.applyPull(
        pullOf(
          pullJson(
            expenses: [expenseJson(pizza)],
            receipts: [
              receiptJson(
                uuid(30),
                pizza,
                sha256: sha256.convert(jpeg).toString(),
              ),
            ],
          ),
        ),
      );
      return (await repositoryWith(noServer).watch(pizza).first).single;
    }

    final thumbnailPath =
        '/api/v1/groups/$groupId/expenses/$pizza/receipts/${uuid(30)}'
        '/thumbnail';

    test("loads the server's thumbnail once, not the file", () async {
      final item = await storedPhoto();
      final http = FakeHttp((_) => ResponseBody.fromBytes([1, 2, 3], 200));
      final repository = repositoryWith(http);

      final first = await repository.thumbnail(await rom(), item);
      final second = await repository.thumbnail(await rom(), item);

      expect(await first.readAsBytes(), [1, 2, 3]);
      expect(second.path, first.path);
      expect([for (final r in http.requests) r.path], [thumbnailPath]);
    });

    test('uses the file when it is on the device already', () async {
      final item = await storedPhoto();
      final repository = repositoryWith(
        FakeHttp((_) => ResponseBody.fromBytes(jpeg, 200)),
      );
      final file = await repository.file(await rom(), item);

      final thumbnail = await repositoryWith(noServer)
          .thumbnail(await rom(), item);

      expect(thumbnail.path, file.path);
    });

    test('falls back to the file without a thumbnail', () async {
      final item = await storedPhoto();
      final http = FakeHttp(
        (request) => request.path == thumbnailPath
            ? jsonResponse({
                'type': 'about:blank',
                'title': 'Not Found',
                'status': 404,
                'code': 'no_thumbnail',
              }, status: 404)
            : ResponseBody.fromBytes(jpeg, 200),
      );

      final file = await repositoryWith(http).thumbnail(await rom(), item);

      expect(await file.readAsBytes(), jpeg);
      expect(http.requests, hasLength(2));
    });
  });

  test('a download that does not match its hash is not kept', () async {
    await store.applyPull(
      pullOf(
        pullJson(
          expenses: [expenseJson(pizza)],
          receipts: [receiptJson(uuid(30), pizza, sha256: 'b' * 64)],
        ),
      ),
    );
    final http = FakeHttp((_) => ResponseBody.fromBytes(jpeg, 200));
    final repository = repositoryWith(http);
    final item = (await repository.watch(pizza).first).single;

    await expectLater(
      repository.file(await rom(), item),
      throwsA(isA<ReceiptDownloadException>()),
    );
    expect(Directory('${root.path}/cache').listSync(), isEmpty);
  });

  test('a hash that is none never names a file', () async {
    await store.applyPull(
      pullOf(
        pullJson(
          expenses: [expenseJson(pizza)],
          receipts: [receiptJson(uuid(30), pizza, sha256: '../../databases/x')],
        ),
      ),
    );
    final repository = repositoryWith(noServer);
    final item = (await repository.watch(pizza).first).single;

    await expectLater(
      repository.file(await rom(), item),
      throwsA(isA<ReceiptDownloadException>()),
    );
  });

  test('receipts waiting for an expense gone on the server go too', () async {
    final repository = repositoryWith(noServer);
    final prepared = await repository.prepare(await picked(pdf));
    await repository.add(await rom(), pizza, [prepared]);

    await store.applyPull(pullOf(pullJson(deletedExpenseIds: [pizza])));

    expect(await db.select(db.receiptUploads).get(), isEmpty);
  });

  group('uploading', () {
    Future<PreparedReceipt> queue({String? expenseId}) async {
      final repository = repositoryWith(noServer);
      final prepared = await repository.prepare(await picked(pdf));
      await repository.add(await rom(), expenseId ?? pizza, [prepared]);
      return prepared;
    }

    test("sends the file and keeps the server's receipt", () async {
      final prepared = await queue();
      final http = FakeHttp(
        (request) => jsonResponse(
          receiptJson(
            prepared.id,
            pizza,
            mediaType: 'application/pdf',
            size: pdf.length,
          ),
        ),
      );

      await ReceiptUploader(fakeApi(http), files).uploadAll(store);

      final request = http.requests.single;
      expect(request.method, 'PUT');
      expect(
        request.path,
        '/api/v1/groups/$groupId/expenses/$pizza/receipts/${prepared.id}',
      );
      expect(request.headers[Headers.contentLengthHeader], pdf.length);
      expect(await db.select(db.receiptUploads).get(), isEmpty);
      expect((await db.select(db.receipts).getSingle()).id, prepared.id);
      // The file moves into the cache, so showing it needs no download.
      expect((await files.upload(prepared.id)).existsSync(), isFalse);
      expect(
        (await files.cached(
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        )).readAsBytesSync(),
        pdf,
      );
    });

    test('waits while the expense is not on the server yet', () async {
      await queue();
      await store.enqueue(
        Mutation.deleteExpense(groupId: groupId, expenseId: pizza, version: 1),
      );

      await ReceiptUploader(fakeApi(noServer), files).uploadAll(store);

      expect(await db.select(db.receiptUploads).get(), hasLength(1));
    });

    test('a refusal for good waits for the user', () async {
      final prepared = await queue();
      final http = FakeHttp(
        (_) => jsonResponse({
          'status': 413,
          'code': 'receipt_too_large',
        }, status: 413),
      );

      await ReceiptUploader(fakeApi(http), files).uploadAll(store);
      await ReceiptUploader(fakeApi(http), files).uploadAll(store);

      final row = await db.select(db.receiptUploads).getSingle();
      expect(row.refusedStatus, 413);
      expect(row.refusedCode, 'receipt_too_large');
      // Refused ones are not sent again, and their file stays.
      expect(http.requests, hasLength(1));
      expect((await files.upload(prepared.id)).existsSync(), isTrue);
    });

    test('too many uploads end the round and keep them all', () async {
      await queue();
      await queue();
      final http = FakeHttp(
        (request) => jsonResponse({
          'type': 'about:blank',
          'title': 'Too Many Requests',
          'status': 429,
          'code': 'too_many_uploads',
        }, status: 429),
      );

      await ReceiptUploader(fakeApi(http), files).uploadAll(store);

      expect(http.requests, hasLength(1));
      final rows = await db.select(db.receiptUploads).get();
      expect(rows, hasLength(2));
      expect(rows.map((r) => r.refusedStatus), everyElement(isNull));
    });

    test('a lost connection ends the round and keeps the upload', () async {
      await queue();
      final http = FakeHttp(
        (request) => throw DioException.connectionError(
          requestOptions: request,
          reason: 'offline',
        ),
      );

      await expectLater(
        ReceiptUploader(fakeApi(http), files).uploadAll(store),
        throwsA(isA<DioException>()),
      );
      final row = await db.select(db.receiptUploads).getSingle();
      expect(row.refusedStatus, isNull);
    });
  });

  test('sweeping keeps young files and those waiting', () async {
    final now = DateTime.now();
    final waiting = await files.upload('waiting');
    final young = await files.upload('young');
    final old = await files.upload('old');
    for (final file in [waiting, young, old]) {
      file.writeAsStringSync('x');
    }
    final lastWeek = now.subtract(const Duration(days: 7));
    waiting.setLastModifiedSync(lastWeek);
    old.setLastModifiedSync(lastWeek);

    await files.sweep({'waiting'}, now: now);

    expect(waiting.existsSync(), isTrue);
    expect(young.existsSync(), isTrue);
    expect(old.existsSync(), isFalse);
  });
}
