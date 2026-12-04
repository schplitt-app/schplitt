//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/add_category_mutation.dart';
import 'package:schplitt_api/src/model/add_category_request.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'mutation_request_one_of6.g.dart';

/// MutationRequestOneOf6
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [categoryId]
/// * [category]
/// * [type]
@BuiltValue()
abstract class MutationRequestOneOf6
    implements
        AddCategoryMutation,
        Built<MutationRequestOneOf6, MutationRequestOneOf6Builder> {
  @BuiltValueField(wireName: r'type')
  MutationRequestOneOf6TypeEnum get type;
  // enum typeEnum {  addCategory,  };

  MutationRequestOneOf6._();

  factory MutationRequestOneOf6([
    void updates(MutationRequestOneOf6Builder b),
  ]) = _$MutationRequestOneOf6;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MutationRequestOneOf6Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MutationRequestOneOf6> get serializer =>
      _$MutationRequestOneOf6Serializer();
}

class _$MutationRequestOneOf6Serializer
    implements PrimitiveSerializer<MutationRequestOneOf6> {
  @override
  final Iterable<Type> types = const [
    MutationRequestOneOf6,
    _$MutationRequestOneOf6,
  ];

  @override
  final String wireName = r'MutationRequestOneOf6';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MutationRequestOneOf6 object, {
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
      specifiedType: const FullType(MutationRequestOneOf6TypeEnum),
    );
    yield r'category';
    yield serializers.serialize(
      object.category,
      specifiedType: const FullType(AddCategoryRequest),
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
    MutationRequestOneOf6 object, {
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
    required MutationRequestOneOf6Builder result,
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
            specifiedType: const FullType(MutationRequestOneOf6TypeEnum),
          ) as MutationRequestOneOf6TypeEnum;
          result.type = valueDes;
          break;
        case r'category':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(AddCategoryRequest),
          ) as AddCategoryRequest;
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
  MutationRequestOneOf6 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MutationRequestOneOf6Builder();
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

class MutationRequestOneOf6TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'addCategory')
  static const MutationRequestOneOf6TypeEnum addCategory =
      _$mutationRequestOneOf6TypeEnum_addCategory;

  static Serializer<MutationRequestOneOf6TypeEnum> get serializer =>
      _$mutationRequestOneOf6TypeEnumSerializer;

  const MutationRequestOneOf6TypeEnum._(String name) : super(name);

  static BuiltSet<MutationRequestOneOf6TypeEnum> get values =>
      _$mutationRequestOneOf6TypeEnumValues;
  static MutationRequestOneOf6TypeEnum valueOf(String name) =>
      _$mutationRequestOneOf6TypeEnumValueOf(name);
}
