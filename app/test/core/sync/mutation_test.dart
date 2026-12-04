import 'package:built_collection/built_collection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt_api/schplitt_api.dart';

import '../../helpers/sync_fixtures.dart';

void main() {
  UpdateExpenseRequest update({int version = 2}) => UpdateExpenseRequest(
    (b) => b
      ..version = version
      ..title = 'Pizza'
      ..spentOn = Date(2026, 11, 14)
      ..amount = 4000
      ..currency = 'EUR'
      ..payers = ListBuilder([
        PayerRequest(
          (p) => p
            ..memberId = alice
            ..amount = 4000,
        ),
      ])
      ..splitMethod = SplitMethod.equal
      ..shares = ListBuilder([ShareRequest((s) => s.memberId = alice)]),
  );

  test('is written as pushChanges takes it', () {
    final mutation = Mutation.updateExpense(
      groupId: groupId,
      expenseId: uuid(10),
      expense: update(),
    );

    expect(mutation.body, {
      'type': 'updateExpense',
      'id': mutation.id,
      'groupId': groupId,
      'expenseId': uuid(10),
      'expense': {
        'version': 2,
        'title': 'Pizza',
        'spentOn': '2026-11-14',
        'amount': 4000,
        'currency': 'EUR',
        'payers': [
          {'memberId': alice, 'amount': 4000},
        ],
        'splitMethod': 'equal',
        'shares': [
          {'memberId': alice},
        ],
      },
    });
    expect(mutation.entityId, uuid(10));
  });

  test('gets a UUIDv7 of its own', () {
    final mutation = Mutation.deleteExpense(
      groupId: groupId,
      expenseId: uuid(10),
      version: 1,
    );

    expect(mutation.id[14], '7');
  });

  test('reads back what it wrote', () {
    final mutation = Mutation.deleteReceipt(
      groupId: groupId,
      expenseId: uuid(10),
      receiptId: uuid(30),
      version: 4,
    );

    final read = Mutation.fromJson(mutation.toJson());

    expect(read, mutation);
    expect(read.entityId, uuid(30));
    expect(read.body['expenseId'], uuid(10));
  });

  test('refuses what is not a mutation', () {
    expect(
      () => Mutation.fromJson('{"type": "dropTables"}'),
      throwsFormatException,
    );
  });

  group('rebasedOnto', () {
    test('sets the version of a change in its request', () {
      final mutation = Mutation.updateExpense(
        groupId: groupId,
        expenseId: uuid(10),
        expense: update(),
      );

      final again = mutation.rebasedOnto(7)!;

      expect(again.request!['version'], 7);
      expect(again.request!['title'], 'Pizza');
      expect(again.id, isNot(mutation.id));
    });

    test('sets the version of a deletion', () {
      final again = Mutation.deleteCategory(
        groupId: groupId,
        categoryId: uuid(50),
        version: 1,
      ).rebasedOnto(5)!;

      expect(again.body['version'], 5);
    });

    test('has nothing to rebase for creations', () {
      final mutation = Mutation.addPlaceholder(
        groupId: groupId,
        memberId: uuid(4),
        member: AddPlaceholderRequest((b) => b.displayName = 'Carol'),
      );

      expect(mutation.rebasedOnto(2), isNull);
    });
  });
}
