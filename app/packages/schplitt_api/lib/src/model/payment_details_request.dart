//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'payment_details_request.g.dart';

/// Where the user wants to be paid back. Replaces what was saved: a part left out, `null` or blank is cleared.
///
/// Properties:
/// * [paypalMe] - A PayPal.Me name, or the user's own `paypal.me/<name>` link, of which only the name is kept.
/// * [iban] - Spaces and lower case allowed.
/// * [accountHolder] - Only with an IBAN, 1 to 70 characters.
/// * [wero] - A phone number starting with `+` or `00`, or an e-mail address.
@BuiltValue()
abstract class PaymentDetailsRequest
    implements Built<PaymentDetailsRequest, PaymentDetailsRequestBuilder> {
  /// A PayPal.Me name, or the user's own `paypal.me/<name>` link, of which only the name is kept.
  @BuiltValueField(wireName: r'paypalMe')
  String? get paypalMe;

  /// Spaces and lower case allowed.
  @BuiltValueField(wireName: r'iban')
  String? get iban;

  /// Only with an IBAN, 1 to 70 characters.
  @BuiltValueField(wireName: r'accountHolder')
  String? get accountHolder;

  /// A phone number starting with `+` or `00`, or an e-mail address.
  @BuiltValueField(wireName: r'wero')
  String? get wero;

  PaymentDetailsRequest._();

  factory PaymentDetailsRequest([
    void updates(PaymentDetailsRequestBuilder b),
  ]) = _$PaymentDetailsRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(PaymentDetailsRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<PaymentDetailsRequest> get serializer =>
      _$PaymentDetailsRequestSerializer();
}

class _$PaymentDetailsRequestSerializer
    implements PrimitiveSerializer<PaymentDetailsRequest> {
  @override
  final Iterable<Type> types = const [
    PaymentDetailsRequest,
    _$PaymentDetailsRequest,
  ];

  @override
  final String wireName = r'PaymentDetailsRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    PaymentDetailsRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    if (object.paypalMe != null) {
      yield r'paypalMe';
      yield serializers.serialize(
        object.paypalMe,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.iban != null) {
      yield r'iban';
      yield serializers.serialize(
        object.iban,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.accountHolder != null) {
      yield r'accountHolder';
      yield serializers.serialize(
        object.accountHolder,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.wero != null) {
      yield r'wero';
      yield serializers.serialize(
        object.wero,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    PaymentDetailsRequest object, {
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
    required PaymentDetailsRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'paypalMe':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.paypalMe = valueDes;
          break;
        case r'iban':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.iban = valueDes;
          break;
        case r'accountHolder':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.accountHolder = valueDes;
          break;
        case r'wero':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.wero = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  PaymentDetailsRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = PaymentDetailsRequestBuilder();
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
