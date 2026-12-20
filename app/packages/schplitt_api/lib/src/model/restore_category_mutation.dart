//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'restore_category_mutation.g.dart';

/// Brings back a built-in category the group deleted, as `restoreCategory`.
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [categoryId]
@BuiltValue(instantiable: false)
abstract class RestoreCategoryMutation {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'groupId')
  String get groupId;

  @BuiltValueField(wireName: r'categoryId')
  String get categoryId;

  @BuiltValueSerializer(custom: true)
  static Serializer<RestoreCategoryMutation> get serializer =>
      _$RestoreCategoryMutationSerializer();
}

class _$RestoreCategoryMutationSerializer
    implements PrimitiveSerializer<RestoreCategoryMutation> {
  @override
  final Iterable<Type> types = const [RestoreCategoryMutation];

  @override
  final String wireName = r'RestoreCategoryMutation';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    RestoreCategoryMutation object, {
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
  }

  @override
  Object serialize(
    Serializers serializers,
    RestoreCategoryMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  RestoreCategoryMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($RestoreCategoryMutation),
    ) as $RestoreCategoryMutation;
  }
}

/// a concrete implementation of [RestoreCategoryMutation], since [RestoreCategoryMutation] is not instantiable
@BuiltValue(instantiable: true)
abstract class $RestoreCategoryMutation
    implements
        RestoreCategoryMutation,
        Built<$RestoreCategoryMutation, $RestoreCategoryMutationBuilder> {
  $RestoreCategoryMutation._();

  factory $RestoreCategoryMutation([
    void Function($RestoreCategoryMutationBuilder)? updates,
  ]) = _$$RestoreCategoryMutation;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($RestoreCategoryMutationBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$RestoreCategoryMutation> get serializer =>
      _$$RestoreCategoryMutationSerializer();
}

class _$$RestoreCategoryMutationSerializer
    implements PrimitiveSerializer<$RestoreCategoryMutation> {
  @override
  final Iterable<Type> types = const [
    $RestoreCategoryMutation,
    _$$RestoreCategoryMutation,
  ];

  @override
  final String wireName = r'$RestoreCategoryMutation';

  @override
  Object serialize(
    Serializers serializers,
    $RestoreCategoryMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(RestoreCategoryMutation),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required RestoreCategoryMutationBuilder result,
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
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  $RestoreCategoryMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $RestoreCategoryMutationBuilder();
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
