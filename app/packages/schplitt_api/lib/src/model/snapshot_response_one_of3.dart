//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/snapshot_payer_response.dart';
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/split_method.dart';
import 'package:schplitt_api/src/model/snapshot_share_response.dart';
import 'package:schplitt_api/src/model/date.dart';
import 'package:schplitt_api/src/model/expense_snapshot_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'snapshot_response_one_of3.g.dart';

/// SnapshotResponseOneOf3
///
/// Properties:
/// * [title]
/// * [categoryId]
/// * [spentOn]
/// * [amount] - In minor units of `currency`.
/// * [currency]
/// * [exchangeRate]
/// * [baseAmount] - In minor units of the group's base currency.
/// * [splitMethod]
/// * [note]
/// * [payers] - Ordered by member ID.
/// * [shares] - Ordered by member ID.
/// * [type]
@BuiltValue()
abstract class SnapshotResponseOneOf3
    implements
        ExpenseSnapshotResponse,
        Built<SnapshotResponseOneOf3, SnapshotResponseOneOf3Builder> {
  @BuiltValueField(wireName: r'type')
  SnapshotResponseOneOf3TypeEnum get type;
  // enum typeEnum {  expense,  };

  SnapshotResponseOneOf3._();

  factory SnapshotResponseOneOf3([
    void updates(SnapshotResponseOneOf3Builder b),
  ]) = _$SnapshotResponseOneOf3;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SnapshotResponseOneOf3Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SnapshotResponseOneOf3> get serializer =>
      _$SnapshotResponseOneOf3Serializer();
}

class _$SnapshotResponseOneOf3Serializer
    implements PrimitiveSerializer<SnapshotResponseOneOf3> {
  @override
  final Iterable<Type> types = const [
    SnapshotResponseOneOf3,
    _$SnapshotResponseOneOf3,
  ];

  @override
  final String wireName = r'SnapshotResponseOneOf3';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SnapshotResponseOneOf3 object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'payers';
    yield serializers.serialize(
      object.payers,
      specifiedType: const FullType(BuiltList, [
        FullType(SnapshotPayerResponse),
      ]),
    );
    yield r'shares';
    yield serializers.serialize(
      object.shares,
      specifiedType: const FullType(BuiltList, [
        FullType(SnapshotShareResponse),
      ]),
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
    yield r'spentOn';
    yield serializers.serialize(
      object.spentOn,
      specifiedType: const FullType(Date),
    );
    if (object.exchangeRate != null) {
      yield r'exchangeRate';
      yield serializers.serialize(
        object.exchangeRate,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'currency';
    yield serializers.serialize(
      object.currency,
      specifiedType: const FullType(String),
    );
    yield r'type';
    yield serializers.serialize(
      object.type,
      specifiedType: const FullType(SnapshotResponseOneOf3TypeEnum),
    );
    yield r'title';
    yield serializers.serialize(
      object.title,
      specifiedType: const FullType(String),
    );
    if (object.categoryId != null) {
      yield r'categoryId';
      yield serializers.serialize(
        object.categoryId,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'baseAmount';
    yield serializers.serialize(
      object.baseAmount,
      specifiedType: const FullType(int),
    );
    yield r'splitMethod';
    yield serializers.serialize(
      object.splitMethod,
      specifiedType: const FullType(SplitMethod),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SnapshotResponseOneOf3 object, {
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
    required SnapshotResponseOneOf3Builder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'payers':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(SnapshotPayerResponse),
            ]),
          ) as BuiltList<SnapshotPayerResponse>;
          result.payers.replace(valueDes);
          break;
        case r'shares':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(SnapshotShareResponse),
            ]),
          ) as BuiltList<SnapshotShareResponse>;
          result.shares.replace(valueDes);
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
        case r'spentOn':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(Date),
          ) as Date;
          result.spentOn = valueDes;
          break;
        case r'exchangeRate':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.exchangeRate = valueDes;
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
            specifiedType: const FullType(SnapshotResponseOneOf3TypeEnum),
          ) as SnapshotResponseOneOf3TypeEnum;
          result.type = valueDes;
          break;
        case r'title':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.title = valueDes;
          break;
        case r'categoryId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.categoryId = valueDes;
          break;
        case r'baseAmount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.baseAmount = valueDes;
          break;
        case r'splitMethod':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SplitMethod),
          ) as SplitMethod;
          result.splitMethod = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SnapshotResponseOneOf3 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SnapshotResponseOneOf3Builder();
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

class SnapshotResponseOneOf3TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'expense')
  static const SnapshotResponseOneOf3TypeEnum expense =
      _$snapshotResponseOneOf3TypeEnum_expense;

  static Serializer<SnapshotResponseOneOf3TypeEnum> get serializer =>
      _$snapshotResponseOneOf3TypeEnumSerializer;

  const SnapshotResponseOneOf3TypeEnum._(String name) : super(name);

  static BuiltSet<SnapshotResponseOneOf3TypeEnum> get values =>
      _$snapshotResponseOneOf3TypeEnumValues;
  static SnapshotResponseOneOf3TypeEnum valueOf(String name) =>
      _$snapshotResponseOneOf3TypeEnumValueOf(name);
}
