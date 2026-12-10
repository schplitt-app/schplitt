//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/receipt_response.dart';
import 'package:schplitt_api/src/model/expense_response.dart';
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/group_response.dart';
import 'package:schplitt_api/src/model/payment_response.dart';
import 'package:schplitt_api/src/model/category_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'pull_response.g.dart';

/// A group as it is now, with the expenses and payments that changed.
///
/// Properties:
/// * [group] - As `getGroup` returns it, with every member.
/// * [categories] - Every category the group's expenses can use, as `listCategories` returns them; categories missing here are deleted.
/// * [expenses] - Expenses that changed since `since`, ordered by ID. A pull may repeat some that came before; apply them by ID and version.
/// * [payments] - Payments that changed since `since`, ordered by ID.
/// * [receipts] - Receipts of expenses that are not deleted, changed since `since`, ordered by ID; their files come from `getReceipt`.
/// * [deletedExpenseIds] - Expenses deleted since `since`; empty without `since`.
/// * [deletedPaymentIds] - Payments deleted since `since`; empty without `since`.
/// * [deletedReceiptIds] - Receipts deleted since `since`; empty without `since`. Receipts of deleted expenses go with them.
/// * [cursor] - Pass it as `since` to the next pull.
/// * [complete] - `true` without `since`, or if `since` does not fit the server's history (say, after it restored a backup): the pull has every expense and payment, so the client replaces what it stored. In pages, only all pages together have them: replace only after the last.
/// * [nextPage] - Set if more pages follow: pass it as `page` to get the next one. The last page has none; its `cursor` is the one to keep, the same on every page.
@BuiltValue()
abstract class PullResponse
    implements Built<PullResponse, PullResponseBuilder> {
  /// As `getGroup` returns it, with every member.
  @BuiltValueField(wireName: r'group')
  GroupResponse get group;

  /// Every category the group's expenses can use, as `listCategories` returns them; categories missing here are deleted.
  @BuiltValueField(wireName: r'categories')
  BuiltList<CategoryResponse> get categories;

  /// Expenses that changed since `since`, ordered by ID. A pull may repeat some that came before; apply them by ID and version.
  @BuiltValueField(wireName: r'expenses')
  BuiltList<ExpenseResponse> get expenses;

  /// Payments that changed since `since`, ordered by ID.
  @BuiltValueField(wireName: r'payments')
  BuiltList<PaymentResponse> get payments;

  /// Receipts of expenses that are not deleted, changed since `since`, ordered by ID; their files come from `getReceipt`.
  @BuiltValueField(wireName: r'receipts')
  BuiltList<ReceiptResponse> get receipts;

  /// Expenses deleted since `since`; empty without `since`.
  @BuiltValueField(wireName: r'deletedExpenseIds')
  BuiltList<String> get deletedExpenseIds;

  /// Payments deleted since `since`; empty without `since`.
  @BuiltValueField(wireName: r'deletedPaymentIds')
  BuiltList<String> get deletedPaymentIds;

  /// Receipts deleted since `since`; empty without `since`. Receipts of deleted expenses go with them.
  @BuiltValueField(wireName: r'deletedReceiptIds')
  BuiltList<String> get deletedReceiptIds;

  /// Pass it as `since` to the next pull.
  @BuiltValueField(wireName: r'cursor')
  String get cursor;

  /// `true` without `since`, or if `since` does not fit the server's history (say, after it restored a backup): the pull has every expense and payment, so the client replaces what it stored. In pages, only all pages together have them: replace only after the last.
  @BuiltValueField(wireName: r'complete')
  bool get complete;

  /// Set if more pages follow: pass it as `page` to get the next one. The last page has none; its `cursor` is the one to keep, the same on every page.
  @BuiltValueField(wireName: r'nextPage')
  String? get nextPage;

  PullResponse._();

  factory PullResponse([void updates(PullResponseBuilder b)]) = _$PullResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(PullResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<PullResponse> get serializer => _$PullResponseSerializer();
}

class _$PullResponseSerializer implements PrimitiveSerializer<PullResponse> {
  @override
  final Iterable<Type> types = const [PullResponse, _$PullResponse];

  @override
  final String wireName = r'PullResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    PullResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'group';
    yield serializers.serialize(
      object.group,
      specifiedType: const FullType(GroupResponse),
    );
    yield r'categories';
    yield serializers.serialize(
      object.categories,
      specifiedType: const FullType(BuiltList, [FullType(CategoryResponse)]),
    );
    yield r'expenses';
    yield serializers.serialize(
      object.expenses,
      specifiedType: const FullType(BuiltList, [FullType(ExpenseResponse)]),
    );
    yield r'payments';
    yield serializers.serialize(
      object.payments,
      specifiedType: const FullType(BuiltList, [FullType(PaymentResponse)]),
    );
    yield r'receipts';
    yield serializers.serialize(
      object.receipts,
      specifiedType: const FullType(BuiltList, [FullType(ReceiptResponse)]),
    );
    yield r'deletedExpenseIds';
    yield serializers.serialize(
      object.deletedExpenseIds,
      specifiedType: const FullType(BuiltList, [FullType(String)]),
    );
    yield r'deletedPaymentIds';
    yield serializers.serialize(
      object.deletedPaymentIds,
      specifiedType: const FullType(BuiltList, [FullType(String)]),
    );
    yield r'deletedReceiptIds';
    yield serializers.serialize(
      object.deletedReceiptIds,
      specifiedType: const FullType(BuiltList, [FullType(String)]),
    );
    yield r'cursor';
    yield serializers.serialize(
      object.cursor,
      specifiedType: const FullType(String),
    );
    yield r'complete';
    yield serializers.serialize(
      object.complete,
      specifiedType: const FullType(bool),
    );
    if (object.nextPage != null) {
      yield r'nextPage';
      yield serializers.serialize(
        object.nextPage,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    PullResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required PullResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'group':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(GroupResponse),
          ) as GroupResponse;
          result.group.replace(valueDes);
          break;
        case r'categories':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(CategoryResponse),
            ]),
          ) as BuiltList<CategoryResponse>;
          result.categories.replace(valueDes);
          break;
        case r'expenses':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(ExpenseResponse),
            ]),
          ) as BuiltList<ExpenseResponse>;
          result.expenses.replace(valueDes);
          break;
        case r'payments':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(PaymentResponse),
            ]),
          ) as BuiltList<PaymentResponse>;
          result.payments.replace(valueDes);
          break;
        case r'receipts':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(ReceiptResponse),
            ]),
          ) as BuiltList<ReceiptResponse>;
          result.receipts.replace(valueDes);
          break;
        case r'deletedExpenseIds':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(String)]),
          ) as BuiltList<String>;
          result.deletedExpenseIds.replace(valueDes);
          break;
        case r'deletedPaymentIds':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(String)]),
          ) as BuiltList<String>;
          result.deletedPaymentIds.replace(valueDes);
          break;
        case r'deletedReceiptIds':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(String)]),
          ) as BuiltList<String>;
          result.deletedReceiptIds.replace(valueDes);
          break;
        case r'cursor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.cursor = valueDes;
          break;
        case r'complete':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.complete = valueDes;
          break;
        case r'nextPage':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.nextPage = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  PullResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = PullResponseBuilder();
    final serializedList = (serialized as Iterable<Object?>).toList();
    final unhandled = <Object?>[];
    _deserializeProperties(
      serializers,
      serialized,
      specifiedType: specifiedType,
      serializedList: serializedList,
      unhandled: unhandled,
      result: result,
    );
    return result.build();
  }
}
