//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/mutation_request_one_of2.dart';
import 'package:schplitt_api/src/model/mutation_request_one_of12.dart';
import 'package:schplitt_api/src/model/mutation_request_one_of5.dart';
import 'package:schplitt_api/src/model/add_placeholder_request.dart';
import 'package:schplitt_api/src/model/mutation_request_one_of9.dart';
import 'package:schplitt_api/src/model/rename_category_request.dart';
import 'package:schplitt_api/src/model/mutation_request_one_of.dart';
import 'package:schplitt_api/src/model/mutation_request_one_of7.dart';
import 'package:schplitt_api/src/model/mutation_request_one_of11.dart';
import 'package:schplitt_api/src/model/mutation_request_one_of4.dart';
import 'package:schplitt_api/src/model/mutation_request_one_of1.dart';
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/mutation_request_one_of10.dart';
import 'package:schplitt_api/src/model/mutation_request_one_of3.dart';
import 'package:schplitt_api/src/model/mutation_request_one_of6.dart';
import 'package:schplitt_api/src/model/mutation_request_one_of8.dart';
import 'package:schplitt_api/src/model/update_expense_request.dart';
import 'package:schplitt_api/src/model/update_payment_request.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';
import 'package:one_of/one_of.dart';

part 'mutation_request.g.dart';

/// A change from a client's outbox. `type` names the operation that makes it online; the body is that operation's request. Every mutation has an `id` of its own, a UUID the client chooses, and the group it changes. New expenses, payments, categories and placeholders bring their ID, a `UUIDv7`.
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [expenseId]
/// * [expense]
/// * [type]
/// * [version] - The version the removal is based on.
/// * [paymentId]
/// * [payment]
/// * [categoryId]
/// * [category]
/// * [memberId]
/// * [member]
/// * [receiptId]
@BuiltValue()
abstract class MutationRequest
    implements Built<MutationRequest, MutationRequestBuilder> {
  /// One Of [MutationRequestOneOf], [MutationRequestOneOf1], [MutationRequestOneOf10], [MutationRequestOneOf11], [MutationRequestOneOf12], [MutationRequestOneOf2], [MutationRequestOneOf3], [MutationRequestOneOf4], [MutationRequestOneOf5], [MutationRequestOneOf6], [MutationRequestOneOf7], [MutationRequestOneOf8], [MutationRequestOneOf9]
  OneOf get oneOf;

  MutationRequest._();

  factory MutationRequest([void updates(MutationRequestBuilder b)]) =
      _$MutationRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MutationRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MutationRequest> get serializer =>
      _$MutationRequestSerializer();
}

class _$MutationRequestSerializer
    implements PrimitiveSerializer<MutationRequest> {
  @override
  final Iterable<Type> types = const [MutationRequest, _$MutationRequest];

  @override
  final String wireName = r'MutationRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MutationRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {}

  @override
  Object serialize(
    Serializers serializers,
    MutationRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final oneOf = object.oneOf;
    return serializers.serialize(
      oneOf.value,
      specifiedType: FullType(oneOf.valueType),
    )!;
  }

  @override
  MutationRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MutationRequestBuilder();
    Object? oneOfDataSrc;
    final targetType = const FullType(OneOf, [
      FullType(MutationRequestOneOf),
      FullType(MutationRequestOneOf1),
      FullType(MutationRequestOneOf2),
      FullType(MutationRequestOneOf3),
      FullType(MutationRequestOneOf4),
      FullType(MutationRequestOneOf5),
      FullType(MutationRequestOneOf6),
      FullType(MutationRequestOneOf7),
      FullType(MutationRequestOneOf8),
      FullType(MutationRequestOneOf9),
      FullType(MutationRequestOneOf10),
      FullType(MutationRequestOneOf11),
      FullType(MutationRequestOneOf12),
    ]);
    oneOfDataSrc = serialized;
    result.oneOf = serializers.deserialize(
      oneOfDataSrc,
      specifiedType: targetType,
    ) as OneOf;
    return result.build();
  }
}

class MutationRequestTypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'createExpense')
  static const MutationRequestTypeEnum createExpense =
      _$mutationRequestTypeEnum_createExpense;
  @BuiltValueEnumConst(wireName: r'updateExpense')
  static const MutationRequestTypeEnum updateExpense =
      _$mutationRequestTypeEnum_updateExpense;
  @BuiltValueEnumConst(wireName: r'deleteExpense')
  static const MutationRequestTypeEnum deleteExpense =
      _$mutationRequestTypeEnum_deleteExpense;
  @BuiltValueEnumConst(wireName: r'createPayment')
  static const MutationRequestTypeEnum createPayment =
      _$mutationRequestTypeEnum_createPayment;
  @BuiltValueEnumConst(wireName: r'updatePayment')
  static const MutationRequestTypeEnum updatePayment =
      _$mutationRequestTypeEnum_updatePayment;
  @BuiltValueEnumConst(wireName: r'deletePayment')
  static const MutationRequestTypeEnum deletePayment =
      _$mutationRequestTypeEnum_deletePayment;
  @BuiltValueEnumConst(wireName: r'addCategory')
  static const MutationRequestTypeEnum addCategory =
      _$mutationRequestTypeEnum_addCategory;
  @BuiltValueEnumConst(wireName: r'renameCategory')
  static const MutationRequestTypeEnum renameCategory =
      _$mutationRequestTypeEnum_renameCategory;
  @BuiltValueEnumConst(wireName: r'deleteCategory')
  static const MutationRequestTypeEnum deleteCategory =
      _$mutationRequestTypeEnum_deleteCategory;
  @BuiltValueEnumConst(wireName: r'addPlaceholder')
  static const MutationRequestTypeEnum addPlaceholder =
      _$mutationRequestTypeEnum_addPlaceholder;
  @BuiltValueEnumConst(wireName: r'deleteReceipt')
  static const MutationRequestTypeEnum deleteReceipt =
      _$mutationRequestTypeEnum_deleteReceipt;
  @BuiltValueEnumConst(wireName: r'removeMember')
  static const MutationRequestTypeEnum removeMember =
      _$mutationRequestTypeEnum_removeMember;
  @BuiltValueEnumConst(wireName: r'restoreCategory')
  static const MutationRequestTypeEnum restoreCategory =
      _$mutationRequestTypeEnum_restoreCategory;

  static Serializer<MutationRequestTypeEnum> get serializer =>
      _$mutationRequestTypeEnumSerializer;

  const MutationRequestTypeEnum._(String name) : super(name);

  static BuiltSet<MutationRequestTypeEnum> get values =>
      _$mutationRequestTypeEnumValues;
  static MutationRequestTypeEnum valueOf(String name) =>
      _$mutationRequestTypeEnumValueOf(name);
}
