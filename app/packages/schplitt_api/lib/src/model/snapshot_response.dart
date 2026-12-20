//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/snapshot_payer_response.dart';
import 'package:schplitt_api/src/model/member_role.dart';
import 'package:schplitt_api/src/model/snapshot_response_one_of1.dart';
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/split_method.dart';
import 'package:schplitt_api/src/model/snapshot_response_one_of2.dart';
import 'package:schplitt_api/src/model/agent_access_dto.dart';
import 'package:schplitt_api/src/model/snapshot_share_response.dart';
import 'package:schplitt_api/src/model/date.dart';
import 'package:schplitt_api/src/model/snapshot_response_one_of3.dart';
import 'package:schplitt_api/src/model/snapshot_response_one_of.dart';
import 'package:schplitt_api/src/model/snapshot_response_one_of4.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';
import 'package:one_of/one_of.dart';

part 'snapshot_response.g.dart';

/// An object's state, told apart by `type`.
///
/// Properties:
/// * [name] - For a built-in category its `key`, for clients that do not know that field.
/// * [baseCurrency]
/// * [membersCanInvite]
/// * [membersCanManageMembers]
/// * [membersCanEditAllEntries]
/// * [aiAccess] - Servers before 0.1.0-rc.11 leave it out; read it as `add`.
/// * [type]
/// * [role]
/// * [placeholder]
/// * [key] - Set for built-in categories; show it in the user's language.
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
/// * [fromMemberId]
/// * [toMemberId]
/// * [paidOn]
@BuiltValue()
abstract class SnapshotResponse
    implements Built<SnapshotResponse, SnapshotResponseBuilder> {
  /// One Of [SnapshotResponseOneOf], [SnapshotResponseOneOf1], [SnapshotResponseOneOf2], [SnapshotResponseOneOf3], [SnapshotResponseOneOf4]
  OneOf get oneOf;

  SnapshotResponse._();

  factory SnapshotResponse([void updates(SnapshotResponseBuilder b)]) =
      _$SnapshotResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SnapshotResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SnapshotResponse> get serializer =>
      _$SnapshotResponseSerializer();
}

class _$SnapshotResponseSerializer
    implements PrimitiveSerializer<SnapshotResponse> {
  @override
  final Iterable<Type> types = const [SnapshotResponse, _$SnapshotResponse];

  @override
  final String wireName = r'SnapshotResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SnapshotResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {}

  @override
  Object serialize(
    Serializers serializers,
    SnapshotResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final oneOf = object.oneOf;
    return serializers.serialize(
      oneOf.value,
      specifiedType: FullType(oneOf.valueType),
    )!;
  }

  @override
  SnapshotResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SnapshotResponseBuilder();
    Object? oneOfDataSrc;
    final targetType = const FullType(OneOf, [
      FullType(SnapshotResponseOneOf),
      FullType(SnapshotResponseOneOf1),
      FullType(SnapshotResponseOneOf2),
      FullType(SnapshotResponseOneOf3),
      FullType(SnapshotResponseOneOf4),
    ]);
    oneOfDataSrc = serialized;
    result.oneOf = serializers.deserialize(
      oneOfDataSrc,
      specifiedType: targetType,
    ) as OneOf;
    return result.build();
  }
}

class SnapshotResponseTypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'group')
  static const SnapshotResponseTypeEnum group =
      _$snapshotResponseTypeEnum_group;
  @BuiltValueEnumConst(wireName: r'member')
  static const SnapshotResponseTypeEnum member =
      _$snapshotResponseTypeEnum_member;
  @BuiltValueEnumConst(wireName: r'category')
  static const SnapshotResponseTypeEnum category =
      _$snapshotResponseTypeEnum_category;
  @BuiltValueEnumConst(wireName: r'expense')
  static const SnapshotResponseTypeEnum expense =
      _$snapshotResponseTypeEnum_expense;
  @BuiltValueEnumConst(wireName: r'payment')
  static const SnapshotResponseTypeEnum payment =
      _$snapshotResponseTypeEnum_payment;

  static Serializer<SnapshotResponseTypeEnum> get serializer =>
      _$snapshotResponseTypeEnumSerializer;

  const SnapshotResponseTypeEnum._(String name) : super(name);

  static BuiltSet<SnapshotResponseTypeEnum> get values =>
      _$snapshotResponseTypeEnumValues;
  static SnapshotResponseTypeEnum valueOf(String name) =>
      _$snapshotResponseTypeEnumValueOf(name);
}
