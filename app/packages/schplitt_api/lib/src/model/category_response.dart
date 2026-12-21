//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'category_response.g.dart';

/// A category: built in, with a `key`, or the group's own, with a `name`.
///
/// Properties:
/// * [id]
/// * [key] - Set for built-in categories, which every group has until it deletes them; clients show it in the user's language. Known keys: `groceries`, `restaurants`, `transport`, `accommodation`, `activities`, `shopping`, `household`, `rent`, `utilities`, `health`, `gifts`, `other`; clients show unknown keys as `other`.
/// * [name] - Set for the group's own categories.
/// * [icon] - The icon of a group's own category, a key from `api/category-icons.json` such as `ski`; `null` for the tag and for built-in categories, which have theirs by `key`. Show unknown keys as the tag.
/// * [createdBy] - The member who added a group's own category, also after they left; `null` for built-in categories and once the creator's account is deleted.
/// * [version] - Send it back when renaming or deleting the category; built-in ones always have the same.
@BuiltValue()
abstract class CategoryResponse
    implements Built<CategoryResponse, CategoryResponseBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  /// Set for built-in categories, which every group has until it deletes them; clients show it in the user's language. Known keys: `groceries`, `restaurants`, `transport`, `accommodation`, `activities`, `shopping`, `household`, `rent`, `utilities`, `health`, `gifts`, `other`; clients show unknown keys as `other`.
  @BuiltValueField(wireName: r'key')
  String? get key;

  /// Set for the group's own categories.
  @BuiltValueField(wireName: r'name')
  String? get name;

  /// The icon of a group's own category, a key from `api/category-icons.json` such as `ski`; `null` for the tag and for built-in categories, which have theirs by `key`. Show unknown keys as the tag.
  @BuiltValueField(wireName: r'icon')
  String? get icon;

  /// The member who added a group's own category, also after they left; `null` for built-in categories and once the creator's account is deleted.
  @BuiltValueField(wireName: r'createdBy')
  String? get createdBy;

  /// Send it back when renaming or deleting the category; built-in ones always have the same.
  @BuiltValueField(wireName: r'version')
  int get version;

  CategoryResponse._();

  factory CategoryResponse([void updates(CategoryResponseBuilder b)]) =
      _$CategoryResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CategoryResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CategoryResponse> get serializer =>
      _$CategoryResponseSerializer();
}

class _$CategoryResponseSerializer
    implements PrimitiveSerializer<CategoryResponse> {
  @override
  final Iterable<Type> types = const [CategoryResponse, _$CategoryResponse];

  @override
  final String wireName = r'CategoryResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CategoryResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    if (object.key != null) {
      yield r'key';
      yield serializers.serialize(
        object.key,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.name != null) {
      yield r'name';
      yield serializers.serialize(
        object.name,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.icon != null) {
      yield r'icon';
      yield serializers.serialize(
        object.icon,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.createdBy != null) {
      yield r'createdBy';
      yield serializers.serialize(
        object.createdBy,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    CategoryResponse object, {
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
    required CategoryResponseBuilder result,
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
        case r'key':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.key = valueDes;
          break;
        case r'name':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.name = valueDes;
          break;
        case r'icon':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.icon = valueDes;
          break;
        case r'createdBy':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.createdBy = valueDes;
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
  CategoryResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CategoryResponseBuilder();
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
