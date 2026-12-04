//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/exchange_rate_source.dart';
import 'package:schplitt_api/src/model/date.dart';
import 'package:schplitt_api/src/model/payment_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'entry_response_one_of1.g.dart';

/// EntryResponseOneOf1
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
/// * [type]
@BuiltValue()
abstract class EntryResponseOneOf1
    implements
        PaymentResponse,
        Built<EntryResponseOneOf1, EntryResponseOneOf1Builder> {
  @BuiltValueField(wireName: r'type')
  EntryResponseOneOf1TypeEnum get type;
  // enum typeEnum {  payment,  };

  EntryResponseOneOf1._();

  factory EntryResponseOneOf1([void updates(EntryResponseOneOf1Builder b)]) =
      _$EntryResponseOneOf1;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(EntryResponseOneOf1Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<EntryResponseOneOf1> get serializer =>
      _$EntryResponseOneOf1Serializer();
}

class _$EntryResponseOneOf1Serializer
    implements PrimitiveSerializer<EntryResponseOneOf1> {
  @override
  final Iterable<Type> types = const [
    EntryResponseOneOf1,
    _$EntryResponseOneOf1,
  ];

  @override
  final String wireName = r'EntryResponseOneOf1';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    EntryResponseOneOf1 object, {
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
    yield r'toMemberId';
    yield serializers.serialize(
      object.toMemberId,
      specifiedType: const FullType(String),
    );
    yield r'type';
    yield serializers.serialize(
      object.type,
      specifiedType: const FullType(EntryResponseOneOf1TypeEnum),
    );
    yield r'paidOn';
    yield serializers.serialize(
      object.paidOn,
      specifiedType: const FullType(Date),
    );
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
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
    if (object.exchangeRate != null) {
      yield r'exchangeRate';
      yield serializers.serialize(
        object.exchangeRate,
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
    yield r'currency';
    yield serializers.serialize(
      object.currency,
      specifiedType: const FullType(String),
    );
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    EntryResponseOneOf1 object, {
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
    required EntryResponseOneOf1Builder result,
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
        case r'toMemberId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.toMemberId = valueDes;
          break;
        case r'type':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(EntryResponseOneOf1TypeEnum),
          ) as EntryResponseOneOf1TypeEnum;
          result.type = valueDes;
          break;
        case r'paidOn':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(Date),
          ) as Date;
          result.paidOn = valueDes;
          break;
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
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
        case r'exchangeRate':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.exchangeRate = valueDes;
          break;
        case r'createdBy':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.createdBy = valueDes;
          break;
        case r'currency':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.currency = valueDes;
          break;
        case r'id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.id = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  EntryResponseOneOf1 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = EntryResponseOneOf1Builder();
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

class EntryResponseOneOf1TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'payment')
  static const EntryResponseOneOf1TypeEnum payment =
      _$entryResponseOneOf1TypeEnum_payment;

  static Serializer<EntryResponseOneOf1TypeEnum> get serializer =>
      _$entryResponseOneOf1TypeEnumSerializer;

  const EntryResponseOneOf1TypeEnum._(String name) : super(name);

  static BuiltSet<EntryResponseOneOf1TypeEnum> get values =>
      _$entryResponseOneOf1TypeEnumValues;
  static EntryResponseOneOf1TypeEnum valueOf(String name) =>
      _$entryResponseOneOf1TypeEnumValueOf(name);
}
