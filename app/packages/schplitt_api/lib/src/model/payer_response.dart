//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'payer_response.g.dart';

/// What a member paid for an expense.
///
/// Properties:
/// * [memberId]
/// * [amount] - In minor units of the expense's currency.
/// * [baseAmount] - In minor units of the group's base currency.
@BuiltValue()
abstract class PayerResponse
    implements Built<PayerResponse, PayerResponseBuilder> {
  @BuiltValueField(wireName: r'memberId')
  String get memberId;

  /// In minor units of the expense's currency.
  @BuiltValueField(wireName: r'amount')
  int get amount;

  /// In minor units of the group's base currency.
  @BuiltValueField(wireName: r'baseAmount')
  int get baseAmount;

  PayerResponse._();

  factory PayerResponse([void updates(PayerResponseBuilder b)]) =
      _$PayerResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(PayerResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<PayerResponse> get serializer =>
      _$PayerResponseSerializer();
}

class _$PayerResponseSerializer implements PrimitiveSerializer<PayerResponse> {
  @override
  final Iterable<Type> types = const [PayerResponse, _$PayerResponse];

  @override
  final String wireName = r'PayerResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    PayerResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'memberId';
    yield serializers.serialize(
      object.memberId,
      specifiedType: const FullType(String),
    );
    yield r'amount';
    yield serializers.serialize(
      object.amount,
      specifiedType: const FullType(int),
    );
    yield r'baseAmount';
    yield serializers.serialize(
      object.baseAmount,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    PayerResponse object, {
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
    required PayerResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'memberId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.memberId = valueDes;
          break;
        case r'amount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.amount = valueDes;
          break;
        case r'baseAmount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.baseAmount = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  PayerResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = PayerResponseBuilder();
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
