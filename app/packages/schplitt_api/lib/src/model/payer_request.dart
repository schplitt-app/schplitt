//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'payer_request.g.dart';

/// A member who paid for an expense.
///
/// Properties:
/// * [memberId]
/// * [amount] - What the member paid, in minor units of the expense's currency.
@BuiltValue()
abstract class PayerRequest
    implements Built<PayerRequest, PayerRequestBuilder> {
  @BuiltValueField(wireName: r'memberId')
  String get memberId;

  /// What the member paid, in minor units of the expense's currency.
  @BuiltValueField(wireName: r'amount')
  int get amount;

  PayerRequest._();

  factory PayerRequest([void updates(PayerRequestBuilder b)]) = _$PayerRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(PayerRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<PayerRequest> get serializer => _$PayerRequestSerializer();
}

class _$PayerRequestSerializer implements PrimitiveSerializer<PayerRequest> {
  @override
  final Iterable<Type> types = const [PayerRequest, _$PayerRequest];

  @override
  final String wireName = r'PayerRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    PayerRequest object, {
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
  }

  @override
  Object serialize(
    Serializers serializers,
    PayerRequest object, {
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
    required PayerRequestBuilder result,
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
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  PayerRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = PayerRequestBuilder();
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
