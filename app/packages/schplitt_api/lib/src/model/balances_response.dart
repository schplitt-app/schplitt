//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/balance_response.dart';
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/transfer_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'balances_response.g.dart';

/// BalancesResponse
///
/// Properties:
/// * [currency] - The group's base currency; all amounts are in it.
/// * [balances] - Members whose balance is not zero, ordered by member ID; they add up to zero.
/// * [transfers] - Suggested transfers that bring every balance to zero, at most one transfer fewer than members with a balance. Debtors pay creditors they were with in an expense or a payment where they can; the largest debtor pays the largest creditor otherwise (ADR 0003). Record one as a payment once it is made.
@BuiltValue()
abstract class BalancesResponse
    implements Built<BalancesResponse, BalancesResponseBuilder> {
  /// The group's base currency; all amounts are in it.
  @BuiltValueField(wireName: r'currency')
  String get currency;

  /// Members whose balance is not zero, ordered by member ID; they add up to zero.
  @BuiltValueField(wireName: r'balances')
  BuiltList<BalanceResponse> get balances;

  /// Suggested transfers that bring every balance to zero, at most one transfer fewer than members with a balance. Debtors pay creditors they were with in an expense or a payment where they can; the largest debtor pays the largest creditor otherwise (ADR 0003). Record one as a payment once it is made.
  @BuiltValueField(wireName: r'transfers')
  BuiltList<TransferResponse> get transfers;

  BalancesResponse._();

  factory BalancesResponse([void updates(BalancesResponseBuilder b)]) =
      _$BalancesResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(BalancesResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<BalancesResponse> get serializer =>
      _$BalancesResponseSerializer();
}

class _$BalancesResponseSerializer
    implements PrimitiveSerializer<BalancesResponse> {
  @override
  final Iterable<Type> types = const [BalancesResponse, _$BalancesResponse];

  @override
  final String wireName = r'BalancesResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    BalancesResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'currency';
    yield serializers.serialize(
      object.currency,
      specifiedType: const FullType(String),
    );
    yield r'balances';
    yield serializers.serialize(
      object.balances,
      specifiedType: const FullType(BuiltList, [FullType(BalanceResponse)]),
    );
    yield r'transfers';
    yield serializers.serialize(
      object.transfers,
      specifiedType: const FullType(BuiltList, [FullType(TransferResponse)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    BalancesResponse object, {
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
    required BalancesResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'currency':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.currency = valueDes;
          break;
        case r'balances':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(BalanceResponse),
            ]),
          ) as BuiltList<BalanceResponse>;
          result.balances.replace(valueDes);
          break;
        case r'transfers':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(TransferResponse),
            ]),
          ) as BuiltList<TransferResponse>;
          result.transfers.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  BalancesResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = BalancesResponseBuilder();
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
