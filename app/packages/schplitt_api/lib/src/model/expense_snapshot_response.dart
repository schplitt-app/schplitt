//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/snapshot_payer_response.dart';
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/split_method.dart';
import 'package:schplitt_api/src/model/snapshot_share_response.dart';
import 'package:schplitt_api/src/model/date.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'expense_snapshot_response.g.dart';

/// ExpenseSnapshotResponse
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
@BuiltValue(instantiable: false)
abstract class ExpenseSnapshotResponse {
  @BuiltValueField(wireName: r'title')
  String get title;

  @BuiltValueField(wireName: r'categoryId')
  String? get categoryId;

  @BuiltValueField(wireName: r'spentOn')
  Date get spentOn;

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

  @BuiltValueField(wireName: r'splitMethod')
  SplitMethod get splitMethod;
  // enum splitMethodEnum {  equal,  shares,  percent,  exact,  };

  @BuiltValueField(wireName: r'note')
  String? get note;

  /// Ordered by member ID.
  @BuiltValueField(wireName: r'payers')
  BuiltList<SnapshotPayerResponse> get payers;

  /// Ordered by member ID.
  @BuiltValueField(wireName: r'shares')
  BuiltList<SnapshotShareResponse> get shares;

  @BuiltValueSerializer(custom: true)
  static Serializer<ExpenseSnapshotResponse> get serializer =>
      _$ExpenseSnapshotResponseSerializer();
}

class _$ExpenseSnapshotResponseSerializer
    implements PrimitiveSerializer<ExpenseSnapshotResponse> {
  @override
  final Iterable<Type> types = const [ExpenseSnapshotResponse];

  @override
  final String wireName = r'ExpenseSnapshotResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ExpenseSnapshotResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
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
    yield r'spentOn';
    yield serializers.serialize(
      object.spentOn,
      specifiedType: const FullType(Date),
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
    yield r'splitMethod';
    yield serializers.serialize(
      object.splitMethod,
      specifiedType: const FullType(SplitMethod),
    );
    if (object.note != null) {
      yield r'note';
      yield serializers.serialize(
        object.note,
        specifiedType: const FullType.nullable(String),
      );
    }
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
  }

  @override
  Object serialize(
    Serializers serializers,
    ExpenseSnapshotResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  ExpenseSnapshotResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($ExpenseSnapshotResponse),
    ) as $ExpenseSnapshotResponse;
  }
}

/// a concrete implementation of [ExpenseSnapshotResponse], since [ExpenseSnapshotResponse] is not instantiable
@BuiltValue(instantiable: true)
abstract class $ExpenseSnapshotResponse
    implements
        ExpenseSnapshotResponse,
        Built<$ExpenseSnapshotResponse, $ExpenseSnapshotResponseBuilder> {
  $ExpenseSnapshotResponse._();

  factory $ExpenseSnapshotResponse([
    void Function($ExpenseSnapshotResponseBuilder)? updates,
  ]) = _$$ExpenseSnapshotResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($ExpenseSnapshotResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$ExpenseSnapshotResponse> get serializer =>
      _$$ExpenseSnapshotResponseSerializer();
}

class _$$ExpenseSnapshotResponseSerializer
    implements PrimitiveSerializer<$ExpenseSnapshotResponse> {
  @override
  final Iterable<Type> types = const [
    $ExpenseSnapshotResponse,
    _$$ExpenseSnapshotResponse,
  ];

  @override
  final String wireName = r'$ExpenseSnapshotResponse';

  @override
  Object serialize(
    Serializers serializers,
    $ExpenseSnapshotResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(ExpenseSnapshotResponse),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required ExpenseSnapshotResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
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
        case r'spentOn':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(Date),
          ) as Date;
          result.spentOn = valueDes;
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
        case r'splitMethod':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SplitMethod),
          ) as SplitMethod;
          result.splitMethod = valueDes;
          break;
        case r'note':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.note = valueDes;
          break;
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
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  $ExpenseSnapshotResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $ExpenseSnapshotResponseBuilder();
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
