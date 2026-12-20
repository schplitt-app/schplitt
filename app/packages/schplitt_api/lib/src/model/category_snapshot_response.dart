//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'category_snapshot_response.g.dart';

/// One of the group's own categories, or a built-in one the group deleted (`deleted`) or restored (`created`).
///
/// Properties:
/// * [name] - For a built-in category its `key`, for clients that do not know that field.
/// * [key] - Set for built-in categories; show it in the user's language.
@BuiltValue(instantiable: false)
abstract class CategorySnapshotResponse {
  /// For a built-in category its `key`, for clients that do not know that field.
  @BuiltValueField(wireName: r'name')
  String get name;

  /// Set for built-in categories; show it in the user's language.
  @BuiltValueField(wireName: r'key')
  String? get key;

  @BuiltValueSerializer(custom: true)
  static Serializer<CategorySnapshotResponse> get serializer =>
      _$CategorySnapshotResponseSerializer();
}

class _$CategorySnapshotResponseSerializer
    implements PrimitiveSerializer<CategorySnapshotResponse> {
  @override
  final Iterable<Type> types = const [CategorySnapshotResponse];

  @override
  final String wireName = r'CategorySnapshotResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CategorySnapshotResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'name';
    yield serializers.serialize(
      object.name,
      specifiedType: const FullType(String),
    );
    if (object.key != null) {
      yield r'key';
      yield serializers.serialize(
        object.key,
        specifiedType: const FullType(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    CategorySnapshotResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  CategorySnapshotResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($CategorySnapshotResponse),
    ) as $CategorySnapshotResponse;
  }
}

/// a concrete implementation of [CategorySnapshotResponse], since [CategorySnapshotResponse] is not instantiable
@BuiltValue(instantiable: true)
abstract class $CategorySnapshotResponse
    implements
        CategorySnapshotResponse,
        Built<$CategorySnapshotResponse, $CategorySnapshotResponseBuilder> {
  $CategorySnapshotResponse._();

  factory $CategorySnapshotResponse([
    void Function($CategorySnapshotResponseBuilder)? updates,
  ]) = _$$CategorySnapshotResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($CategorySnapshotResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$CategorySnapshotResponse> get serializer =>
      _$$CategorySnapshotResponseSerializer();
}

class _$$CategorySnapshotResponseSerializer
    implements PrimitiveSerializer<$CategorySnapshotResponse> {
  @override
  final Iterable<Type> types = const [
    $CategorySnapshotResponse,
    _$$CategorySnapshotResponse,
  ];

  @override
  final String wireName = r'$CategorySnapshotResponse';

  @override
  Object serialize(
    Serializers serializers,
    $CategorySnapshotResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(CategorySnapshotResponse),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required CategorySnapshotResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'name':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.name = valueDes;
          break;
        case r'key':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.key = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  $CategorySnapshotResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $CategorySnapshotResponseBuilder();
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
