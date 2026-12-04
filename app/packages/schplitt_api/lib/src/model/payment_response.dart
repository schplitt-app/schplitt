//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/exchange_rate_source.dart';
import 'package:schplitt_api/src/model/date.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'payment_response.g.dart';

/// PaymentResponse
///
/// Properties:
/// * [id]
/// * [fromMemberId]
/// * [toMemberId]
/// * [amount] - In minor units of `currency`.
/// * [currency]
/// * [exchangeRate] - Set for payments in a foreign currency.
/// * [rateSource]
/// * [baseAmount] - The amount in minor units of the group's base currency, converted once when the payment was saved.
/// * [paidOn]
/// * [note]
/// * [createdBy] - The member who recorded it, also after they left; `null` once their account is deleted.
/// * [version] - Send it back when changing or deleting the payment.
@BuiltValue(instantiable: false)
abstract class PaymentResponse {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'fromMemberId')
  String get fromMemberId;

  @BuiltValueField(wireName: r'toMemberId')
  String get toMemberId;

  /// In minor units of `currency`.
  @BuiltValueField(wireName: r'amount')
  int get amount;

  @BuiltValueField(wireName: r'currency')
  String get currency;

  /// Set for payments in a foreign currency.
  @BuiltValueField(wireName: r'exchangeRate')
  String? get exchangeRate;

  @BuiltValueField(wireName: r'rateSource')
  ExchangeRateSource? get rateSource;
  // enum rateSourceEnum {  ecb,  manual,  };

  /// The amount in minor units of the group's base currency, converted once when the payment was saved.
  @BuiltValueField(wireName: r'baseAmount')
  int get baseAmount;

  @BuiltValueField(wireName: r'paidOn')
  Date get paidOn;

  @BuiltValueField(wireName: r'note')
  String? get note;

  /// The member who recorded it, also after they left; `null` once their account is deleted.
  @BuiltValueField(wireName: r'createdBy')
  String? get createdBy;

  /// Send it back when changing or deleting the payment.
  @BuiltValueField(wireName: r'version')
  int get version;

  @BuiltValueSerializer(custom: true)
  static Serializer<PaymentResponse> get serializer =>
      _$PaymentResponseSerializer();
}

class _$PaymentResponseSerializer
    implements PrimitiveSerializer<PaymentResponse> {
  @override
  final Iterable<Type> types = const [PaymentResponse];

  @override
  final String wireName = r'PaymentResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    PaymentResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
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
    if (object.rateSource != null) {
      yield r'rateSource';
      yield serializers.serialize(
        object.rateSource,
        specifiedType: const FullType.nullable(ExchangeRateSource),
      );
    }
    yield r'baseAmount';
    yield serializers.serialize(
      object.baseAmount,
      specifiedType: const FullType(int),
    );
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
    if (object.createdBy != null) {
      yield r'createdBy';
      yield serializers.serialize(
        object.createdBy,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    PaymentResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  PaymentResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($PaymentResponse),
    ) as $PaymentResponse;
  }
}

/// a concrete implementation of [PaymentResponse], since [PaymentResponse] is not instantiable
@BuiltValue(instantiable: true)
abstract class $PaymentResponse
    implements
        PaymentResponse,
        Built<$PaymentResponse, $PaymentResponseBuilder> {
  $PaymentResponse._();

  factory $PaymentResponse([void Function($PaymentResponseBuilder)? updates]) =
      _$$PaymentResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($PaymentResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$PaymentResponse> get serializer =>
      _$$PaymentResponseSerializer();
}

class _$$PaymentResponseSerializer
    implements PrimitiveSerializer<$PaymentResponse> {
  @override
  final Iterable<Type> types = const [$PaymentResponse, _$$PaymentResponse];

  @override
  final String wireName = r'$PaymentResponse';

  @override
  Object serialize(
    Serializers serializers,
    $PaymentResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(PaymentResponse),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required PaymentResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.id = valueDes;
          break;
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
        case r'rateSource':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(ExchangeRateSource),
          ) as ExchangeRateSource?;
          if (valueDes == null) continue;
          result.rateSource = valueDes;
          break;
        case r'baseAmount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.baseAmount = valueDes;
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
        case r'createdBy':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.createdBy = valueDes;
          break;
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  $PaymentResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $PaymentResponseBuilder();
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
