import 'dart:convert';

import 'package:built_value/serializer.dart';
import 'package:flutter/foundation.dart';
import 'package:schplitt_api/schplitt_api.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// A new UUIDv7, as the server expects for objects made offline.
String newId() => _uuid.v7();

/// Where a mutation carries the version it is based on.
enum _VersionAt { none, top, request }

/// The changes that work offline (ADR 0007), named as `pushChanges`
/// names them.
enum MutationType {
  createExpense('expenseId', 'expense', _VersionAt.none),
  updateExpense('expenseId', 'expense', _VersionAt.request),
  deleteExpense('expenseId', null, _VersionAt.top),
  createPayment('paymentId', 'payment', _VersionAt.none),
  updatePayment('paymentId', 'payment', _VersionAt.request),
  deletePayment('paymentId', null, _VersionAt.top),
  addCategory('categoryId', 'category', _VersionAt.none),
  renameCategory('categoryId', 'category', _VersionAt.request),
  deleteCategory('categoryId', null, _VersionAt.top),
  addPlaceholder('memberId', 'member', _VersionAt.none),
  deleteReceipt('receiptId', null, _VersionAt.top),
  removeMember('memberId', null, _VersionAt.top),
  restoreCategory('categoryId', null, _VersionAt.none);

  MutationType(this._entityKey, this._requestKey, this._versionAt);

  final String _entityKey;
  final String? _requestKey;
  final _VersionAt _versionAt;

  /// Whether it makes something new, or brings it back, rather than
  /// changing what is there; it is based on no version then.
  bool get creates => _versionAt == _VersionAt.none;

  static MutationType? fromName(String name) {
    for (final type in values) {
      if (type.name == name) return type;
    }
    return null;
  }
}

/// A change made here, to be pushed to the server.
@immutable
class Mutation {
  const Mutation._(this.type, this.body);

  /// Reads what [toJson] wrote; throws [FormatException] otherwise.
  factory Mutation.fromJson(String source) {
    if (jsonDecode(source) case {'type': final String name} && final body) {
      if (MutationType.fromName(name) case final type?) {
        return Mutation._(type, Map<String, Object?>.unmodifiable(body));
      }
    }
    throw const FormatException('not a stored mutation');
  }

  factory Mutation._make(
    MutationType type, {
    required String groupId,
    required String entityId,
    Object? request,
    FullType? requestType,
    int? version,
    Map<String, Object?> extra = const {},
  }) {
    final serialized = requestType == null
        ? null
        : standardSerializers.serialize(request, specifiedType: requestType);
    return Mutation._(
      type,
      Map.unmodifiable({
        'type': type.name,
        'id': newId(),
        'groupId': groupId,
        ...extra,
        type._entityKey: entityId,
        ?type._requestKey: serialized,
        if (type._versionAt == _VersionAt.top) 'version': version,
      }),
    );
  }

  factory Mutation.createExpense({
    required String groupId,
    required String expenseId,
    required CreateExpenseRequest expense,
  }) => Mutation._make(
    MutationType.createExpense,
    groupId: groupId,
    entityId: expenseId,
    request: expense,
    requestType: const FullType(CreateExpenseRequest),
  );

  factory Mutation.updateExpense({
    required String groupId,
    required String expenseId,
    required UpdateExpenseRequest expense,
  }) => Mutation._make(
    MutationType.updateExpense,
    groupId: groupId,
    entityId: expenseId,
    request: expense,
    requestType: const FullType(UpdateExpenseRequest),
  );

  factory Mutation.deleteExpense({
    required String groupId,
    required String expenseId,
    required int version,
  }) => Mutation._make(
    MutationType.deleteExpense,
    groupId: groupId,
    entityId: expenseId,
    version: version,
  );

  factory Mutation.createPayment({
    required String groupId,
    required String paymentId,
    required CreatePaymentRequest payment,
  }) => Mutation._make(
    MutationType.createPayment,
    groupId: groupId,
    entityId: paymentId,
    request: payment,
    requestType: const FullType(CreatePaymentRequest),
  );

  factory Mutation.updatePayment({
    required String groupId,
    required String paymentId,
    required UpdatePaymentRequest payment,
  }) => Mutation._make(
    MutationType.updatePayment,
    groupId: groupId,
    entityId: paymentId,
    request: payment,
    requestType: const FullType(UpdatePaymentRequest),
  );

  factory Mutation.deletePayment({
    required String groupId,
    required String paymentId,
    required int version,
  }) => Mutation._make(
    MutationType.deletePayment,
    groupId: groupId,
    entityId: paymentId,
    version: version,
  );

  factory Mutation.addCategory({
    required String groupId,
    required String categoryId,
    required AddCategoryRequest category,
  }) => Mutation._make(
    MutationType.addCategory,
    groupId: groupId,
    entityId: categoryId,
    request: category,
    requestType: const FullType(AddCategoryRequest),
  );

  factory Mutation.renameCategory({
    required String groupId,
    required String categoryId,
    required RenameCategoryRequest category,
  }) => Mutation._make(
    MutationType.renameCategory,
    groupId: groupId,
    entityId: categoryId,
    request: category,
    requestType: const FullType(RenameCategoryRequest),
  );

  factory Mutation.deleteCategory({
    required String groupId,
    required String categoryId,
    required int version,
  }) => Mutation._make(
    MutationType.deleteCategory,
    groupId: groupId,
    entityId: categoryId,
    version: version,
  );

  /// Brings back a built-in category the group deleted (ADR 0005).
  factory Mutation.restoreCategory({
    required String groupId,
    required String categoryId,
  }) => Mutation._make(
    MutationType.restoreCategory,
    groupId: groupId,
    entityId: categoryId,
  );

  factory Mutation.addPlaceholder({
    required String groupId,
    required String memberId,
    required AddPlaceholderRequest member,
  }) => Mutation._make(
    MutationType.addPlaceholder,
    groupId: groupId,
    entityId: memberId,
    request: member,
    requestType: const FullType(AddPlaceholderRequest),
  );

  factory Mutation.deleteReceipt({
    required String groupId,
    required String expenseId,
    required String receiptId,
    required int version,
  }) => Mutation._make(
    MutationType.deleteReceipt,
    groupId: groupId,
    entityId: receiptId,
    version: version,
    extra: {'expenseId': expenseId},
  );

  /// Removes a member; the app sends it only when it uploads a local
  /// group from which a placeholder with entries was removed (ADR 0007).
  factory Mutation.removeMember({
    required String groupId,
    required String memberId,
    required int version,
  }) => Mutation._make(
    MutationType.removeMember,
    groupId: groupId,
    entityId: memberId,
    version: version,
  );

  final MutationType type;

  /// The mutation as `pushChanges` takes it, `type` included.
  final Map<String, Object?> body;

  String get id => body['id']! as String;
  String get groupId => body['groupId']! as String;

  /// The ID of what it creates, changes or deletes.
  String get entityId => body[type._entityKey]! as String;

  /// What the change sets, e.g. the expense's fields; `null` for
  /// deletions.
  Map<String, Object?>? get request => switch (type._requestKey) {
    final key? => body[key] as Map<String, Object?>?,
    null => null,
  };

  /// The version the change is based on; `null` for creations.
  int? get version => switch (type._versionAt) {
    _VersionAt.none => null,
    _VersionAt.top => body['version'] as int?,
    _VersionAt.request => request?['version'] as int?,
  };

  /// The same mutation based on [version], keeping its ID: for a change
  /// queued after another to the same object, once that one is applied.
  /// `null` for creations, which have no version.
  Mutation? withVersion(int version) {
    final Map<String, Object?> next;
    switch (type._versionAt) {
      case _VersionAt.none:
        return null;
      case _VersionAt.top:
        next = {...body, 'version': version};
      case _VersionAt.request:
        final key = type._requestKey!;
        next = {
          ...body,
          key: {...?request, 'version': version},
        };
    }
    return Mutation._(type, Map.unmodifiable(next));
  }

  /// The same change based on [version], under a new ID, to apply it
  /// again after the server refused it as outdated. `null` for creations.
  Mutation? rebasedOnto(int version) => switch (withVersion(version)) {
    final based? => Mutation._(
      type,
      Map.unmodifiable({...based.body, 'id': newId()}),
    ),
    null => null,
  };

  /// The same expense or payment with [rate] typed by the user instead
  /// of an estimate, under a new ID, to send again after the server found
  /// no rate of its own (`exchange_rate_required`). `null` for other
  /// changes.
  Mutation? withRate(String rate) {
    const rated = {
      MutationType.createExpense,
      MutationType.updateExpense,
      MutationType.createPayment,
      MutationType.updatePayment,
    };
    final key = type._requestKey;
    if (!rated.contains(type) || key == null) return null;
    return Mutation._(
      type,
      Map.unmodifiable({
        ...body,
        'id': newId(),
        key: {...?request, 'exchangeRate': rate},
      }),
    );
  }

  String toJson() => jsonEncode(body);

  @override
  bool operator ==(Object other) =>
      other is Mutation && other.toJson() == toJson();

  @override
  int get hashCode => toJson().hashCode;

  @override
  String toString() => 'Mutation(${type.name} $entityId)';
}
