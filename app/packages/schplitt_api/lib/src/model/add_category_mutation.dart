//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/add_category_request.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'add_category_mutation.g.dart';

/// AddCategoryMutation
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [categoryId]
/// * [category]
@BuiltValue(instantiable: false)
abstract class AddCategoryMutation {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'groupId')
  String get groupId;

  @BuiltValueField(wireName: r'categoryId')
  String get categoryId;

  @BuiltValueField(wireName: r'category')
  AddCategoryRequest get category;

  @BuiltValueSerializer(custom: true)
  static Serializer<AddCategoryMutation> get serializer =>
      _$AddCategoryMutationSerializer();
}

class _$AddCategoryMutationSerializer
    implements PrimitiveSerializer<AddCategoryMutation> {
  @override
  final Iterable<Type> types = const [AddCategoryMutation];

  @override
  final String wireName = r'AddCategoryMutation';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AddCategoryMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'groupId';
    yield serializers.serialize(
      object.groupId,
      specifiedType: const FullType(String),
    );
    yield r'categoryId';
    yield serializers.serialize(
      object.categoryId,
      specifiedType: const FullType(String),
    );
    yield r'category';
    yield serializers.serialize(
      object.category,
      specifiedType: const FullType(AddCategoryRequest),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AddCategoryMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  AddCategoryMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($AddCategoryMutation),
    ) as $AddCategoryMutation;
  }
}

/// a concrete implementation of [AddCategoryMutation], since [AddCategoryMutation] is not instantiable
@BuiltValue(instantiable: true)
abstract class $AddCategoryMutation
    implements
        AddCategoryMutation,
        Built<$AddCategoryMutation, $AddCategoryMutationBuilder> {
  $AddCategoryMutation._();

  factory $AddCategoryMutation([
    void Function($AddCategoryMutationBuilder)? updates,
  ]) = _$$AddCategoryMutation;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($AddCategoryMutationBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$AddCategoryMutation> get serializer =>
      _$$AddCategoryMutationSerializer();
}

class _$$AddCategoryMutationSerializer
    implements PrimitiveSerializer<$AddCategoryMutation> {
  @override
  final Iterable<Type> types = const [
    $AddCategoryMutation,
    _$$AddCategoryMutation,
  ];

  @override
  final String wireName = r'$AddCategoryMutation';

  @override
  Object serialize(
    Serializers serializers,
    $AddCategoryMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(AddCategoryMutation),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required AddCategoryMutationBuilder result,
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
        case r'groupId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.groupId = valueDes;
          break;
        case r'categoryId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.categoryId = valueDes;
          break;
        case r'category':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(AddCategoryRequest),
          ) as AddCategoryRequest;
          result.category.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  $AddCategoryMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $AddCategoryMutationBuilder();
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
