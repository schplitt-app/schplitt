//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'payment_details_response.g.dart';

/// Where a user wants to be paid back; each part `null` if not saved. Schplitt moves no money.
///
/// Properties:
/// * [paypalMe] - A PayPal.Me name, letters and digits only.
/// * [paypalMeLink] - `https://paypal.me/<name>`, never with an amount; the only link to open.
/// * [iban] - In its electronic form, without spaces.
/// * [accountHolder] - Whose account the IBAN is, if not the user's own name.
/// * [wero] - An international phone number (`+49…`) or an e-mail address.
@BuiltValue()
abstract class PaymentDetailsResponse
    implements Built<PaymentDetailsResponse, PaymentDetailsResponseBuilder> {
  /// A PayPal.Me name, letters and digits only.
  @BuiltValueField(wireName: r'paypalMe')
  String? get paypalMe;

  /// `https://paypal.me/<name>`, never with an amount; the only link to open.
  @BuiltValueField(wireName: r'paypalMeLink')
  String? get paypalMeLink;

  /// In its electronic form, without spaces.
  @BuiltValueField(wireName: r'iban')
  String? get iban;

  /// Whose account the IBAN is, if not the user's own name.
  @BuiltValueField(wireName: r'accountHolder')
  String? get accountHolder;

  /// An international phone number (`+49…`) or an e-mail address.
  @BuiltValueField(wireName: r'wero')
  String? get wero;

  PaymentDetailsResponse._();

  factory PaymentDetailsResponse([
    void updates(PaymentDetailsResponseBuilder b),
  ]) = _$PaymentDetailsResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(PaymentDetailsResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<PaymentDetailsResponse> get serializer =>
      _$PaymentDetailsResponseSerializer();
}

class _$PaymentDetailsResponseSerializer
    implements PrimitiveSerializer<PaymentDetailsResponse> {
  @override
  final Iterable<Type> types = const [
    PaymentDetailsResponse,
    _$PaymentDetailsResponse,
  ];

  @override
  final String wireName = r'PaymentDetailsResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    PaymentDetailsResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'paypalMe';
    yield object.paypalMe == null
        ? null
        : serializers.serialize(
            object.paypalMe,
            specifiedType: const FullType.nullable(String),
          );
    yield r'paypalMeLink';
    yield object.paypalMeLink == null
        ? null
        : serializers.serialize(
            object.paypalMeLink,
            specifiedType: const FullType.nullable(String),
          );
    yield r'iban';
    yield object.iban == null
        ? null
        : serializers.serialize(
            object.iban,
            specifiedType: const FullType.nullable(String),
          );
    yield r'accountHolder';
    yield object.accountHolder == null
        ? null
        : serializers.serialize(
            object.accountHolder,
            specifiedType: const FullType.nullable(String),
          );
    yield r'wero';
    yield object.wero == null
        ? null
        : serializers.serialize(
            object.wero,
            specifiedType: const FullType.nullable(String),
          );
  }

  @override
  Object serialize(
    Serializers serializers,
    PaymentDetailsResponse object, {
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
    required PaymentDetailsResponseBuilder result,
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
        case r'paypalMeLink':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.paypalMeLink = valueDes;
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
  PaymentDetailsResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = PaymentDetailsResponseBuilder();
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
