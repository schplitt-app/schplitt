//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/rename_category_request.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'rename_category_mutation.g.dart';

/// RenameCategoryMutation
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [categoryId]
/// * [category]
@BuiltValue(instantiable: false)
abstract class RenameCategoryMutation {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'groupId')
  String get groupId;

  @BuiltValueField(wireName: r'categoryId')
  String get categoryId;

  @BuiltValueField(wireName: r'category')
  RenameCategoryRequest get category;

  @BuiltValueSerializer(custom: true)
  static Serializer<RenameCategoryMutation> get serializer =>
      _$RenameCategoryMutationSerializer();
}

class _$RenameCategoryMutationSerializer
    implements PrimitiveSerializer<RenameCategoryMutation> {
  @override
  final Iterable<Type> types = const [RenameCategoryMutation];

  @override
  final String wireName = r'RenameCategoryMutation';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    RenameCategoryMutation object, {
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
      specifiedType: const FullType(RenameCategoryRequest),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    RenameCategoryMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  RenameCategoryMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($RenameCategoryMutation),
    ) as $RenameCategoryMutation;
  }
}

/// a concrete implementation of [RenameCategoryMutation], since [RenameCategoryMutation] is not instantiable
@BuiltValue(instantiable: true)
abstract class $RenameCategoryMutation
    implements
        RenameCategoryMutation,
        Built<$RenameCategoryMutation, $RenameCategoryMutationBuilder> {
  $RenameCategoryMutation._();

  factory $RenameCategoryMutation([
    void Function($RenameCategoryMutationBuilder)? updates,
  ]) = _$$RenameCategoryMutation;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($RenameCategoryMutationBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$RenameCategoryMutation> get serializer =>
      _$$RenameCategoryMutationSerializer();
}

class _$$RenameCategoryMutationSerializer
    implements PrimitiveSerializer<$RenameCategoryMutation> {
  @override
  final Iterable<Type> types = const [
    $RenameCategoryMutation,
    _$$RenameCategoryMutation,
  ];

  @override
  final String wireName = r'$RenameCategoryMutation';

  @override
  Object serialize(
    Serializers serializers,
    $RenameCategoryMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(RenameCategoryMutation),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required RenameCategoryMutationBuilder result,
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
            specifiedType: const FullType(RenameCategoryRequest),
          ) as RenameCategoryRequest;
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
  $RenameCategoryMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $RenameCategoryMutationBuilder();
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
