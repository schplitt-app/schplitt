//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/delete_expense_mutation.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'mutation_request_one_of2.g.dart';

/// MutationRequestOneOf2
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [expenseId]
/// * [version] - The version the deletion is based on.
/// * [type]
@BuiltValue()
abstract class MutationRequestOneOf2
    implements
        DeleteExpenseMutation,
        Built<MutationRequestOneOf2, MutationRequestOneOf2Builder> {
  @BuiltValueField(wireName: r'type')
  MutationRequestOneOf2TypeEnum get type;
  // enum typeEnum {  deleteExpense,  };

  MutationRequestOneOf2._();

  factory MutationRequestOneOf2([
    void updates(MutationRequestOneOf2Builder b),
  ]) = _$MutationRequestOneOf2;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MutationRequestOneOf2Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MutationRequestOneOf2> get serializer =>
      _$MutationRequestOneOf2Serializer();
}

class _$MutationRequestOneOf2Serializer
    implements PrimitiveSerializer<MutationRequestOneOf2> {
  @override
  final Iterable<Type> types = const [
    MutationRequestOneOf2,
    _$MutationRequestOneOf2,
  ];

  @override
  final String wireName = r'MutationRequestOneOf2';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MutationRequestOneOf2 object, {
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
      specifiedType: const FullType(MutationRequestOneOf2TypeEnum),
    );
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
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
    MutationRequestOneOf2 object, {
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
    required MutationRequestOneOf2Builder result,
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
            specifiedType: const FullType(MutationRequestOneOf2TypeEnum),
          ) as MutationRequestOneOf2TypeEnum;
          result.type = valueDes;
          break;
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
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
  MutationRequestOneOf2 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MutationRequestOneOf2Builder();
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

class MutationRequestOneOf2TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'deleteExpense')
  static const MutationRequestOneOf2TypeEnum deleteExpense =
      _$mutationRequestOneOf2TypeEnum_deleteExpense;

  static Serializer<MutationRequestOneOf2TypeEnum> get serializer =>
      _$mutationRequestOneOf2TypeEnumSerializer;

  const MutationRequestOneOf2TypeEnum._(String name) : super(name);

  static BuiltSet<MutationRequestOneOf2TypeEnum> get values =>
      _$mutationRequestOneOf2TypeEnumValues;
  static MutationRequestOneOf2TypeEnum valueOf(String name) =>
      _$mutationRequestOneOf2TypeEnumValueOf(name);
}
