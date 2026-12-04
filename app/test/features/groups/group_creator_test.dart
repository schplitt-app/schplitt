import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/sync_service.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = memoryDatabase());
  tearDown(() => db.close());

  GroupCreator creatorAnswering({required bool pullWorks}) {
    final api = fakeApi(
      FakeHttp(
        (request) => switch (request.path) {
          '/api/v1/groups' => jsonResponse(groupJson(), status: 201),
          _ when pullWorks => jsonResponse(pullJson(complete: true)),
          _ => throw DioException.connectionError(
            requestOptions: request,
            reason: 'lost',
          ),
        },
      ),
    );
    return GroupCreator(api, SyncService(SyncStore(db), api));
  }

  test('stores the new group', () async {
    final created = await creatorAnswering(pullWorks: true)
        .create(name: 'Rom 2027', baseCurrency: 'EUR');

    expect(created, (id: groupId, stored: true));
    expect(await db.select(db.groups).get(), hasLength(1));
  });

  test('a group the server made counts as created without the pull', () async {
    final created = await creatorAnswering(pullWorks: false)
        .create(name: 'Rom 2027', baseCurrency: 'EUR');

    expect(created, (id: groupId, stored: false));
  });
}
