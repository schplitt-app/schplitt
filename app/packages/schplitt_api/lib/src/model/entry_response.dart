//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/share_response.dart';
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/split_method.dart';
import 'package:schplitt_api/src/model/entry_response_one_of1.dart';
import 'package:schplitt_api/src/model/exchange_rate_source.dart';
import 'package:schplitt_api/src/model/payer_response.dart';
import 'package:schplitt_api/src/model/date.dart';
import 'package:schplitt_api/src/model/entry_response_one_of.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';
import 'package:one_of/one_of.dart';

part 'entry_response.g.dart';

/// An expense or a payment, told apart by `type`.
///
/// Properties:
/// * [id]
/// * [title]
/// * [categoryId]
/// * [spentOn]
/// * [amount] - In minor units of `currency`.
/// * [currency]
/// * [exchangeRate] - Set for payments in a foreign currency.
/// * [rateSource]
/// * [baseAmount] - The amount in minor units of the group's base currency, converted once when the payment was saved.
/// * [payers] - Ordered by member ID; they add up to `amount` and `baseAmount`.
/// * [splitMethod]
/// * [shares] - Ordered by member ID; they add up to `amount` and `baseAmount`.
/// * [note]
/// * [createdBy] - The member who recorded it, also after they left; `null` once their account is deleted.
/// * [version] - Send it back when changing or deleting the payment.
/// * [receiptCount] - How many receipts it has (`…/expenses/{expenseId}/receipts`). A sync pull sends it as it was when the expense last changed: adding a receipt does not change the expense, so clients that sync count the receipts they hold instead. Servers before 0.1.0-rc.10 leave it out; read it as 0 then.
/// * [type]
/// * [fromMemberId]
/// * [toMemberId]
/// * [paidOn]
@BuiltValue()
abstract class EntryResponse
    implements Built<EntryResponse, EntryResponseBuilder> {
  /// One Of [EntryResponseOneOf], [EntryResponseOneOf1]
  OneOf get oneOf;

  EntryResponse._();

  factory EntryResponse([void updates(EntryResponseBuilder b)]) =
      _$EntryResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(EntryResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<EntryResponse> get serializer =>
      _$EntryResponseSerializer();
}

class _$EntryResponseSerializer implements PrimitiveSerializer<EntryResponse> {
  @override
  final Iterable<Type> types = const [EntryResponse, _$EntryResponse];

  @override
  final String wireName = r'EntryResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    EntryResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {}

  @override
  Object serialize(
    Serializers serializers,
    EntryResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final oneOf = object.oneOf;
    return serializers.serialize(
      oneOf.value,
      specifiedType: FullType(oneOf.valueType),
    )!;
  }

  @override
  EntryResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = EntryResponseBuilder();
    Object? oneOfDataSrc;
    final targetType = const FullType(OneOf, [
      FullType(EntryResponseOneOf),
      FullType(EntryResponseOneOf1),
    ]);
    oneOfDataSrc = serialized;
    result.oneOf = serializers.deserialize(
      oneOfDataSrc,
      specifiedType: targetType,
    ) as OneOf;
    return result.build();
  }
}

class EntryResponseTypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'expense')
  static const EntryResponseTypeEnum expense = _$entryResponseTypeEnum_expense;
  @BuiltValueEnumConst(wireName: r'payment')
  static const EntryResponseTypeEnum payment = _$entryResponseTypeEnum_payment;

  static Serializer<EntryResponseTypeEnum> get serializer =>
      _$entryResponseTypeEnumSerializer;

  const EntryResponseTypeEnum._(String name) : super(name);

  static BuiltSet<EntryResponseTypeEnum> get values =>
      _$entryResponseTypeEnumValues;
  static EntryResponseTypeEnum valueOf(String name) =>
      _$entryResponseTypeEnumValueOf(name);
}
