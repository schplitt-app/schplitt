//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/date.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'payment_snapshot_response.g.dart';

/// PaymentSnapshotResponse
///
/// Properties:
/// * [fromMemberId]
/// * [toMemberId]
/// * [amount] - In minor units of `currency`.
/// * [currency]
/// * [exchangeRate]
/// * [baseAmount] - In minor units of the group's base currency.
/// * [paidOn]
/// * [note]
@BuiltValue(instantiable: false)
abstract class PaymentSnapshotResponse {
  @BuiltValueField(wireName: r'fromMemberId')
  String get fromMemberId;

  @BuiltValueField(wireName: r'toMemberId')
  String get toMemberId;

  /// In minor units of `currency`.
  @BuiltValueField(wireName: r'amount')
  int get amount;

  @BuiltValueField(wireName: r'currency')
  String get currency;

  @BuiltValueField(wireName: r'exchangeRate')
  String? get exchangeRate;

  /// In minor units of the group's base currency.
  @BuiltValueField(wireName: r'baseAmount')
  int get baseAmount;

  @BuiltValueField(wireName: r'paidOn')
  Date get paidOn;

  @BuiltValueField(wireName: r'note')
  String? get note;

  @BuiltValueSerializer(custom: true)
  static Serializer<PaymentSnapshotResponse> get serializer =>
      _$PaymentSnapshotResponseSerializer();
}

class _$PaymentSnapshotResponseSerializer
    implements PrimitiveSerializer<PaymentSnapshotResponse> {
  @override
  final Iterable<Type> types = const [PaymentSnapshotResponse];

  @override
  final String wireName = r'PaymentSnapshotResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    PaymentSnapshotResponse object, {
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
  }

  @override
  Object serialize(
    Serializers serializers,
    PaymentSnapshotResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  PaymentSnapshotResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($PaymentSnapshotResponse),
    ) as $PaymentSnapshotResponse;
  }
}

/// a concrete implementation of [PaymentSnapshotResponse], since [PaymentSnapshotResponse] is not instantiable
@BuiltValue(instantiable: true)
abstract class $PaymentSnapshotResponse
    implements
        PaymentSnapshotResponse,
        Built<$PaymentSnapshotResponse, $PaymentSnapshotResponseBuilder> {
  $PaymentSnapshotResponse._();

  factory $PaymentSnapshotResponse([
    void Function($PaymentSnapshotResponseBuilder)? updates,
  ]) = _$$PaymentSnapshotResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($PaymentSnapshotResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$PaymentSnapshotResponse> get serializer =>
      _$$PaymentSnapshotResponseSerializer();
}

class _$$PaymentSnapshotResponseSerializer
    implements PrimitiveSerializer<$PaymentSnapshotResponse> {
  @override
  final Iterable<Type> types = const [
    $PaymentSnapshotResponse,
    _$$PaymentSnapshotResponse,
  ];

  @override
  final String wireName = r'$PaymentSnapshotResponse';

  @override
  Object serialize(
    Serializers serializers,
    $PaymentSnapshotResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(PaymentSnapshotResponse),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required PaymentSnapshotResponseBuilder result,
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
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  $PaymentSnapshotResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $PaymentSnapshotResponseBuilder();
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
