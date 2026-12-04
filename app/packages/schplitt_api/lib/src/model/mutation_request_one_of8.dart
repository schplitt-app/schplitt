//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/delete_category_mutation.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'mutation_request_one_of8.g.dart';

/// MutationRequestOneOf8
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [categoryId]
/// * [version] - The version the deletion is based on.
/// * [type]
@BuiltValue()
abstract class MutationRequestOneOf8
    implements
        DeleteCategoryMutation,
        Built<MutationRequestOneOf8, MutationRequestOneOf8Builder> {
  @BuiltValueField(wireName: r'type')
  MutationRequestOneOf8TypeEnum get type;
  // enum typeEnum {  deleteCategory,  };

  MutationRequestOneOf8._();

  factory MutationRequestOneOf8([
    void updates(MutationRequestOneOf8Builder b),
  ]) = _$MutationRequestOneOf8;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MutationRequestOneOf8Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MutationRequestOneOf8> get serializer =>
      _$MutationRequestOneOf8Serializer();
}

class _$MutationRequestOneOf8Serializer
    implements PrimitiveSerializer<MutationRequestOneOf8> {
  @override
  final Iterable<Type> types = const [
    MutationRequestOneOf8,
    _$MutationRequestOneOf8,
  ];

  @override
  final String wireName = r'MutationRequestOneOf8';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MutationRequestOneOf8 object, {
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
      specifiedType: const FullType(MutationRequestOneOf8TypeEnum),
    );
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
    yield r'categoryId';
    yield serializers.serialize(
      object.categoryId,
      specifiedType: const FullType(String),
    );
    yield r'groupId';
    yield serializers.serialize(
      object.groupId,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf8 object, {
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
    required MutationRequestOneOf8Builder result,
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
            specifiedType: const FullType(MutationRequestOneOf8TypeEnum),
          ) as MutationRequestOneOf8TypeEnum;
          result.type = valueDes;
          break;
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
          break;
        case r'categoryId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.categoryId = valueDes;
          break;
        case r'groupId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.groupId = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  MutationRequestOneOf8 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MutationRequestOneOf8Builder();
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

class MutationRequestOneOf8TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'deleteCategory')
  static const MutationRequestOneOf8TypeEnum deleteCategory =
      _$mutationRequestOneOf8TypeEnum_deleteCategory;

  static Serializer<MutationRequestOneOf8TypeEnum> get serializer =>
      _$mutationRequestOneOf8TypeEnumSerializer;

  const MutationRequestOneOf8TypeEnum._(String name) : super(name);

  static BuiltSet<MutationRequestOneOf8TypeEnum> get values =>
      _$mutationRequestOneOf8TypeEnumValues;
  static MutationRequestOneOf8TypeEnum valueOf(String name) =>
      _$mutationRequestOneOf8TypeEnumValueOf(name);
}
