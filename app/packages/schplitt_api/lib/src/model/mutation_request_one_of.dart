//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/create_expense_mutation.dart';
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/create_expense_request.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'mutation_request_one_of.g.dart';

/// MutationRequestOneOf
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [expenseId]
/// * [expense]
/// * [type]
@BuiltValue()
abstract class MutationRequestOneOf
    implements
        CreateExpenseMutation,
        Built<MutationRequestOneOf, MutationRequestOneOfBuilder> {
  @BuiltValueField(wireName: r'type')
  MutationRequestOneOfTypeEnum get type;
  // enum typeEnum {  createExpense,  };

  MutationRequestOneOf._();

  factory MutationRequestOneOf([void updates(MutationRequestOneOfBuilder b)]) =
      _$MutationRequestOneOf;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MutationRequestOneOfBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MutationRequestOneOf> get serializer =>
      _$MutationRequestOneOfSerializer();
}

class _$MutationRequestOneOfSerializer
    implements PrimitiveSerializer<MutationRequestOneOf> {
  @override
  final Iterable<Type> types = const [
    MutationRequestOneOf,
    _$MutationRequestOneOf,
  ];

  @override
  final String wireName = r'MutationRequestOneOf';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MutationRequestOneOf object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'type';
    yield serializers.serialize(
      object.type,
      specifiedType: const FullType(MutationRequestOneOfTypeEnum),
    );
    yield r'expense';
    yield serializers.serialize(
      object.expense,
      specifiedType: const FullType(CreateExpenseRequest),
    );
    yield r'groupId';
    yield serializers.serialize(
      object.groupId,
      specifiedType: const FullType(String),
    );
    yield r'expenseId';
    yield serializers.serialize(
      object.expenseId,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf object, {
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
    required MutationRequestOneOfBuilder result,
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
        case r'type':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(MutationRequestOneOfTypeEnum),
          ) as MutationRequestOneOfTypeEnum;
          result.type = valueDes;
          break;
        case r'expense':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(CreateExpenseRequest),
          ) as CreateExpenseRequest;
          result.expense.replace(valueDes);
          break;
        case r'groupId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.groupId = valueDes;
          break;
        case r'expenseId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.expenseId = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  MutationRequestOneOf deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MutationRequestOneOfBuilder();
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

class MutationRequestOneOfTypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'createExpense')
  static const MutationRequestOneOfTypeEnum createExpense =
      _$mutationRequestOneOfTypeEnum_createExpense;

  static Serializer<MutationRequestOneOfTypeEnum> get serializer =>
      _$mutationRequestOneOfTypeEnumSerializer;

  const MutationRequestOneOfTypeEnum._(String name) : super(name);

  static BuiltSet<MutationRequestOneOfTypeEnum> get values =>
      _$mutationRequestOneOfTypeEnumValues;
  static MutationRequestOneOfTypeEnum valueOf(String name) =>
      _$mutationRequestOneOfTypeEnumValueOf(name);
}
