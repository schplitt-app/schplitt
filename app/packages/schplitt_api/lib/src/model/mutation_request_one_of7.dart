//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/rename_category_mutation.dart';
import 'package:schplitt_api/src/model/rename_category_request.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'mutation_request_one_of7.g.dart';

/// MutationRequestOneOf7
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [categoryId]
/// * [category]
/// * [type]
@BuiltValue()
abstract class MutationRequestOneOf7
    implements
        RenameCategoryMutation,
        Built<MutationRequestOneOf7, MutationRequestOneOf7Builder> {
  @BuiltValueField(wireName: r'type')
  MutationRequestOneOf7TypeEnum get type;
  // enum typeEnum {  renameCategory,  };

  MutationRequestOneOf7._();

  factory MutationRequestOneOf7([
    void updates(MutationRequestOneOf7Builder b),
  ]) = _$MutationRequestOneOf7;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MutationRequestOneOf7Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MutationRequestOneOf7> get serializer =>
      _$MutationRequestOneOf7Serializer();
}

class _$MutationRequestOneOf7Serializer
    implements PrimitiveSerializer<MutationRequestOneOf7> {
  @override
  final Iterable<Type> types = const [
    MutationRequestOneOf7,
    _$MutationRequestOneOf7,
  ];

  @override
  final String wireName = r'MutationRequestOneOf7';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MutationRequestOneOf7 object, {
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
      specifiedType: const FullType(MutationRequestOneOf7TypeEnum),
    );
    yield r'category';
    yield serializers.serialize(
      object.category,
      specifiedType: const FullType(RenameCategoryRequest),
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
    MutationRequestOneOf7 object, {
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
    required MutationRequestOneOf7Builder result,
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
            specifiedType: const FullType(MutationRequestOneOf7TypeEnum),
          ) as MutationRequestOneOf7TypeEnum;
          result.type = valueDes;
          break;
        case r'category':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(RenameCategoryRequest),
          ) as RenameCategoryRequest;
          result.category.replace(valueDes);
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
  MutationRequestOneOf7 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MutationRequestOneOf7Builder();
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

class MutationRequestOneOf7TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'renameCategory')
  static const MutationRequestOneOf7TypeEnum renameCategory =
      _$mutationRequestOneOf7TypeEnum_renameCategory;

  static Serializer<MutationRequestOneOf7TypeEnum> get serializer =>
      _$mutationRequestOneOf7TypeEnumSerializer;

  const MutationRequestOneOf7TypeEnum._(String name) : super(name);

  static BuiltSet<MutationRequestOneOf7TypeEnum> get values =>
      _$mutationRequestOneOf7TypeEnumValues;
  static MutationRequestOneOf7TypeEnum valueOf(String name) =>
      _$mutationRequestOneOf7TypeEnumValueOf(name);
}
