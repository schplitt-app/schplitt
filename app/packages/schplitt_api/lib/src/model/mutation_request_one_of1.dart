//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/update_expense_request.dart';
import 'package:schplitt_api/src/model/update_expense_mutation.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'mutation_request_one_of1.g.dart';

/// MutationRequestOneOf1
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [expenseId]
/// * [expense]
/// * [type]
@BuiltValue()
abstract class MutationRequestOneOf1
    implements
        UpdateExpenseMutation,
        Built<MutationRequestOneOf1, MutationRequestOneOf1Builder> {
  @BuiltValueField(wireName: r'type')
  MutationRequestOneOf1TypeEnum get type;
  // enum typeEnum {  updateExpense,  };

  MutationRequestOneOf1._();

  factory MutationRequestOneOf1([
    void updates(MutationRequestOneOf1Builder b),
  ]) = _$MutationRequestOneOf1;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MutationRequestOneOf1Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MutationRequestOneOf1> get serializer =>
      _$MutationRequestOneOf1Serializer();
}

class _$MutationRequestOneOf1Serializer
    implements PrimitiveSerializer<MutationRequestOneOf1> {
  @override
  final Iterable<Type> types = const [
    MutationRequestOneOf1,
    _$MutationRequestOneOf1,
  ];

  @override
  final String wireName = r'MutationRequestOneOf1';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MutationRequestOneOf1 object, {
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
      specifiedType: const FullType(MutationRequestOneOf1TypeEnum),
    );
    yield r'expense';
    yield serializers.serialize(
      object.expense,
      specifiedType: const FullType(UpdateExpenseRequest),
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
    MutationRequestOneOf1 object, {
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
    required MutationRequestOneOf1Builder result,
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
            specifiedType: const FullType(MutationRequestOneOf1TypeEnum),
          ) as MutationRequestOneOf1TypeEnum;
          result.type = valueDes;
          break;
        case r'expense':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(UpdateExpenseRequest),
          ) as UpdateExpenseRequest;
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
  MutationRequestOneOf1 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MutationRequestOneOf1Builder();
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

class MutationRequestOneOf1TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'updateExpense')
  static const MutationRequestOneOf1TypeEnum updateExpense =
      _$mutationRequestOneOf1TypeEnum_updateExpense;

  static Serializer<MutationRequestOneOf1TypeEnum> get serializer =>
      _$mutationRequestOneOf1TypeEnumSerializer;

  const MutationRequestOneOf1TypeEnum._(String name) : super(name);

  static BuiltSet<MutationRequestOneOf1TypeEnum> get values =>
      _$mutationRequestOneOf1TypeEnumValues;
  static MutationRequestOneOf1TypeEnum valueOf(String name) =>
      _$mutationRequestOneOf1TypeEnumValueOf(name);
}
