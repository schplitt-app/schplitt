import 'package:built_value/serializer.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt_api/schplitt_api.dart';

import 'fake_http.dart';

/// A fresh store in memory.
AppDatabase memoryDatabase() {
  // Every test opens its own.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  // Streams close at once, so widget tests leave no timers behind.
  return AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
}

/// A UUID numbered [n], e.g. for members and expenses.
String uuid(int n) =>
    '0190a000-0000-7000-8000-${n.toString().padLeft(12, '0')}';

final String groupId = uuid(100);
final String alice = uuid(1);
final String bruno = uuid(2);
final String carla = uuid(3);

/// The generated client, answering from [http].
SchplittApi fakeApi(FakeHttp http) {
  final dio = Dio(BaseOptions(baseUrl: 'https://schplitt.example'))
    ..httpClientAdapter = http;
  return SchplittApi(dio: dio, interceptors: const []);
}

Map<String, Object?> memberJson(
  String id,
  String name, {
  String role = 'member',
  bool removed = false,
}) => {
  'id': id,
  'displayName': name,
  'role': role,
  'placeholder': false,
  'removed': removed,
  'version': 1,
};

Map<String, Object?> groupJson({
  String? id,
  String name = 'Rom 2027',
  List<Map<String, Object?>>? members,
  bool? builtInCategoriesDeletable,
}) => {
  'id': id ?? groupId,
  'name': name,
  'baseCurrency': 'EUR',
  'permissions': {
    'membersCanInvite': true,
    'membersCanManageMembers': false,
    'membersCanEditAllEntries': false,
  },
  'builtInCategoriesDeletable': ?builtInCategoriesDeletable,
  'version': 1,
  'me': alice,
  'members':
      members ??
      [memberJson(alice, 'Alice', role: 'owner'), memberJson(bruno, 'Bruno')],
};

Map<String, Object?> expenseJson(
  String id, {
  String title = 'Pizza',
  String spentOn = '2026-11-14',
  int amount = 4000,
  String currency = 'EUR',
  int? baseAmount,
  String? payer,
  Map<String, int>? shares,
  String? categoryId,
  int version = 1,
}) {
  final base = baseAmount ?? amount;
  final split = shares ?? {alice: base ~/ 2, bruno: base - base ~/ 2};
  return {
    'id': id,
    'title': title,
    'categoryId': ?categoryId,
    'spentOn': spentOn,
    'amount': amount,
    'currency': currency,
    if (currency != 'EUR') 'exchangeRate': '0.5',
    if (currency != 'EUR') 'rateSource': 'manual',
    'baseAmount': base,
    'payers': [
      {'memberId': payer ?? alice, 'amount': amount, 'baseAmount': base},
    ],
    'splitMethod': 'equal',
    'shares': [
      for (final MapEntry(:key, :value) in split.entries)
        {'memberId': key, 'amount': value, 'baseAmount': value},
    ],
    'version': version,
  };
}

Map<String, Object?> paymentJson(
  String id, {
  String? from,
  String? to,
  int amount = 1500,
  String paidOn = '2026-11-15',
  int version = 1,
}) => {
  'id': id,
  'fromMemberId': from ?? bruno,
  'toMemberId': to ?? alice,
  'amount': amount,
  'currency': 'EUR',
  'baseAmount': amount,
  'paidOn': paidOn,
  'version': version,
};

Map<String, Object?> pullJson({
  Map<String, Object?>? group,
  List<Map<String, Object?>> categories = const [],
  List<Map<String, Object?>> expenses = const [],
  List<Map<String, Object?>> payments = const [],
  List<Map<String, Object?>> receipts = const [],
  List<String> deletedExpenseIds = const [],
  List<String> deletedPaymentIds = const [],
  String cursor = '10',
  bool complete = false,
}) => {
  'group': group ?? groupJson(),
  'categories': categories,
  'expenses': expenses,
  'payments': payments,
  'receipts': receipts,
  'deletedExpenseIds': deletedExpenseIds,
  'deletedPaymentIds': deletedPaymentIds,
  'deletedReceiptIds': <Object?>[],
  'cursor': cursor,
  'complete': complete,
};

Map<String, Object?> receiptJson(
  String id,
  String expenseId, {
  String mediaType = 'image/jpeg',
  int size = 1200,
  String sha256 =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
}) => {
  'id': id,
  'expenseId': expenseId,
  'mediaType': mediaType,
  'size': size,
  'sha256': sha256,
  'createdBy': alice,
  'version': 1,
};

PullResponse pullOf(Map<String, Object?> json) =>
    standardSerializers.deserialize(
          json,
          specifiedType: const FullType(PullResponse),
        )!
        as PullResponse;
