//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/date.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'create_payment_request.g.dart';

/// CreatePaymentRequest
///
/// Properties:
/// * [fromMemberId] - Who paid. May be a member who was removed, to settle what they left behind.
/// * [toMemberId] - Who received it; another member, also one who was removed.
/// * [amount] - In minor units of `currency`: 1 to 10^12.
/// * [currency] - ISO 4217 code.
/// * [exchangeRate] - Only if `currency` is not the group's base currency; a decimal string as for expenses. Left out, the payment gets the ECB reference rate of `paidOn`, as expenses do.
/// * [paidOn]
/// * [note] - Up to 2000 characters; may span lines.
@BuiltValue()
abstract class CreatePaymentRequest
    implements Built<CreatePaymentRequest, CreatePaymentRequestBuilder> {
  /// Who paid. May be a member who was removed, to settle what they left behind.
  @BuiltValueField(wireName: r'fromMemberId')
  String get fromMemberId;

  /// Who received it; another member, also one who was removed.
  @BuiltValueField(wireName: r'toMemberId')
  String get toMemberId;

  /// In minor units of `currency`: 1 to 10^12.
  @BuiltValueField(wireName: r'amount')
  int get amount;

  /// ISO 4217 code.
  @BuiltValueField(wireName: r'currency')
  String get currency;

  /// Only if `currency` is not the group's base currency; a decimal string as for expenses. Left out, the payment gets the ECB reference rate of `paidOn`, as expenses do.
  @BuiltValueField(wireName: r'exchangeRate')
  String? get exchangeRate;

  @BuiltValueField(wireName: r'paidOn')
  Date get paidOn;

  /// Up to 2000 characters; may span lines.
  @BuiltValueField(wireName: r'note')
  String? get note;

  CreatePaymentRequest._();

  factory CreatePaymentRequest([void updates(CreatePaymentRequestBuilder b)]) =
      _$CreatePaymentRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CreatePaymentRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CreatePaymentRequest> get serializer =>
      _$CreatePaymentRequestSerializer();
}

class _$CreatePaymentRequestSerializer
    implements PrimitiveSerializer<CreatePaymentRequest> {
  @override
  final Iterable<Type> types = const [
    CreatePaymentRequest,
    _$CreatePaymentRequest,
  ];

  @override
  final String wireName = r'CreatePaymentRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CreatePaymentRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'fromMemberId';
    yield serializers.serialize(
      object.fromMemberId,
      specifiedType: const FullType(String),
    );
    yield r'toMemberId';
    yield serializers.serialize(
      object.toMemberId,
      specifiedType: const FullType(String),
    );
    yield r'amount';
    yield serializers.serialize(
      object.amount,
      specifiedType: const FullType(int),
    );
    yield r'currency';
    yield serializers.serialize(
      object.currency,
      specifiedType: const FullType(String),
    );
    if (object.exchangeRate != null) {
      yield r'exchangeRate';
      yield serializers.serialize(
        object.exchangeRate,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'paidOn';
    yield serializers.serialize(
      object.paidOn,
      specifiedType: const FullType(Date),
    );
    if (object.note != null) {
      yield r'note';
      yield serializers.serialize(
        object.note,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    CreatePaymentRequest object, {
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
    required CreatePaymentRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'fromMemberId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.fromMemberId = valueDes;
          break;
        case r'toMemberId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.toMemberId = valueDes;
          break;
        case r'amount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.amount = valueDes;
          break;
        case r'currency':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.currency = valueDes;
          break;
        case r'exchangeRate':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.exchangeRate = valueDes;
          break;
        case r'paidOn':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(Date),
          ) as Date;
          result.paidOn = valueDes;
          break;
        case r'note':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.note = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CreatePaymentRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CreatePaymentRequestBuilder();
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
