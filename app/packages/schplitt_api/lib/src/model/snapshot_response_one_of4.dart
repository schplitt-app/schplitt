//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/date.dart';
import 'package:schplitt_api/src/model/payment_snapshot_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'snapshot_response_one_of4.g.dart';

/// SnapshotResponseOneOf4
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
/// * [type]
@BuiltValue()
abstract class SnapshotResponseOneOf4
    implements
        PaymentSnapshotResponse,
        Built<SnapshotResponseOneOf4, SnapshotResponseOneOf4Builder> {
  @BuiltValueField(wireName: r'type')
  SnapshotResponseOneOf4TypeEnum get type;
  // enum typeEnum {  payment,  };

  SnapshotResponseOneOf4._();

  factory SnapshotResponseOneOf4([
    void updates(SnapshotResponseOneOf4Builder b),
  ]) = _$SnapshotResponseOneOf4;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SnapshotResponseOneOf4Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SnapshotResponseOneOf4> get serializer =>
      _$SnapshotResponseOneOf4Serializer();
}

class _$SnapshotResponseOneOf4Serializer
    implements PrimitiveSerializer<SnapshotResponseOneOf4> {
  @override
  final Iterable<Type> types = const [
    SnapshotResponseOneOf4,
    _$SnapshotResponseOneOf4,
  ];

  @override
  final String wireName = r'SnapshotResponseOneOf4';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SnapshotResponseOneOf4 object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'fromMemberId';
    yield serializers.serialize(
      object.fromMemberId,
      specifiedType: const FullType(String),
    );
    if (object.note != null) {
      yield r'note';
      yield serializers.serialize(
        object.note,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'amount';
    yield serializers.serialize(
      object.amount,
      specifiedType: const FullType(int),
    );
    if (object.exchangeRate != null) {
      yield r'exchangeRate';
      yield serializers.serialize(
        object.exchangeRate,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'toMemberId';
    yield serializers.serialize(
      object.toMemberId,
      specifiedType: const FullType(String),
    );
    yield r'currency';
    yield serializers.serialize(
      object.currency,
      specifiedType: const FullType(String),
    );
    yield r'type';
    yield serializers.serialize(
      object.type,
      specifiedType: const FullType(SnapshotResponseOneOf4TypeEnum),
    );
    yield r'paidOn';
    yield serializers.serialize(
      object.paidOn,
      specifiedType: const FullType(Date),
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
    SnapshotResponseOneOf4 object, {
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
    required SnapshotResponseOneOf4Builder result,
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
        case r'note':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.note = valueDes;
          break;
        case r'amount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.amount = valueDes;
          break;
        case r'exchangeRate':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.exchangeRate = valueDes;
          break;
        case r'toMemberId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.toMemberId = valueDes;
          break;
        case r'currency':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.currency = valueDes;
          break;
        case r'type':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SnapshotResponseOneOf4TypeEnum),
          ) as SnapshotResponseOneOf4TypeEnum;
          result.type = valueDes;
          break;
        case r'paidOn':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(Date),
          ) as Date;
          result.paidOn = valueDes;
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
  SnapshotResponseOneOf4 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SnapshotResponseOneOf4Builder();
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

class SnapshotResponseOneOf4TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'payment')
  static const SnapshotResponseOneOf4TypeEnum payment =
      _$snapshotResponseOneOf4TypeEnum_payment;

  static Serializer<SnapshotResponseOneOf4TypeEnum> get serializer =>
      _$snapshotResponseOneOf4TypeEnumSerializer;

  const SnapshotResponseOneOf4TypeEnum._(String name) : super(name);

  static BuiltSet<SnapshotResponseOneOf4TypeEnum> get values =>
      _$snapshotResponseOneOf4TypeEnumValues;
  static SnapshotResponseOneOf4TypeEnum valueOf(String name) =>
      _$snapshotResponseOneOf4TypeEnumValueOf(name);
}
