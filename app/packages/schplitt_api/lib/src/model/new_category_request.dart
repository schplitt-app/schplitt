//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'new_category_request.g.dart';

/// A category a new group starts with.
///
/// Properties:
/// * [id] - A UUID version 7 the app chose.
/// * [name] - 1 to 50 characters, unique in the group ignoring case.
/// * [icon] - See `CategoryResponse.icon`.
/// * [template] - The key of the host's category it copies, such as `groceries`, for the app's default categories: then it has no creator, and older clients that name the former built-in category of that key get it.
@BuiltValue()
abstract class NewCategoryRequest
    implements Built<NewCategoryRequest, NewCategoryRequestBuilder> {
  /// A UUID version 7 the app chose.
  @BuiltValueField(wireName: r'id')
  String get id;

  /// 1 to 50 characters, unique in the group ignoring case.
  @BuiltValueField(wireName: r'name')
  String get name;

  /// See `CategoryResponse.icon`.
  @BuiltValueField(wireName: r'icon')
  String? get icon;

  /// The key of the host's category it copies, such as `groceries`, for the app's default categories: then it has no creator, and older clients that name the former built-in category of that key get it.
  @BuiltValueField(wireName: r'template')
  String? get template;

  NewCategoryRequest._();

  factory NewCategoryRequest([void updates(NewCategoryRequestBuilder b)]) =
      _$NewCategoryRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(NewCategoryRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<NewCategoryRequest> get serializer =>
      _$NewCategoryRequestSerializer();
}

class _$NewCategoryRequestSerializer
    implements PrimitiveSerializer<NewCategoryRequest> {
  @override
  final Iterable<Type> types = const [NewCategoryRequest, _$NewCategoryRequest];

  @override
  final String wireName = r'NewCategoryRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    NewCategoryRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'name';
    yield serializers.serialize(
      object.name,
      specifiedType: const FullType(String),
    );
    if (object.icon != null) {
      yield r'icon';
      yield serializers.serialize(
        object.icon,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.template != null) {
      yield r'template';
      yield serializers.serialize(
        object.template,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    NewCategoryRequest object, {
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
    required NewCategoryRequestBuilder result,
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
        case r'name':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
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
        case r'template':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.template = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  NewCategoryRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = NewCategoryRequestBuilder();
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
