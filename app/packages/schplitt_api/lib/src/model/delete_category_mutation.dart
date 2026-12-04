//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'delete_category_mutation.g.dart';

/// DeleteCategoryMutation
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [categoryId]
/// * [version] - The version the deletion is based on.
@BuiltValue(instantiable: false)
abstract class DeleteCategoryMutation {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'groupId')
  String get groupId;

  @BuiltValueField(wireName: r'categoryId')
  String get categoryId;

  /// The version the deletion is based on.
  @BuiltValueField(wireName: r'version')
  int get version;

  @BuiltValueSerializer(custom: true)
  static Serializer<DeleteCategoryMutation> get serializer =>
      _$DeleteCategoryMutationSerializer();
}

class _$DeleteCategoryMutationSerializer
    implements PrimitiveSerializer<DeleteCategoryMutation> {
  @override
  final Iterable<Type> types = const [DeleteCategoryMutation];

  @override
  final String wireName = r'DeleteCategoryMutation';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    DeleteCategoryMutation object, {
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
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    DeleteCategoryMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  DeleteCategoryMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($DeleteCategoryMutation),
    ) as $DeleteCategoryMutation;
  }
}

/// a concrete implementation of [DeleteCategoryMutation], since [DeleteCategoryMutation] is not instantiable
@BuiltValue(instantiable: true)
abstract class $DeleteCategoryMutation
    implements
        DeleteCategoryMutation,
        Built<$DeleteCategoryMutation, $DeleteCategoryMutationBuilder> {
  $DeleteCategoryMutation._();

  factory $DeleteCategoryMutation([
    void Function($DeleteCategoryMutationBuilder)? updates,
  ]) = _$$DeleteCategoryMutation;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($DeleteCategoryMutationBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$DeleteCategoryMutation> get serializer =>
      _$$DeleteCategoryMutationSerializer();
}

class _$$DeleteCategoryMutationSerializer
    implements PrimitiveSerializer<$DeleteCategoryMutation> {
  @override
  final Iterable<Type> types = const [
    $DeleteCategoryMutation,
    _$$DeleteCategoryMutation,
  ];

  @override
  final String wireName = r'$DeleteCategoryMutation';

  @override
  Object serialize(
    Serializers serializers,
    $DeleteCategoryMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(DeleteCategoryMutation),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required DeleteCategoryMutationBuilder result,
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
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  $DeleteCategoryMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $DeleteCategoryMutationBuilder();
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
