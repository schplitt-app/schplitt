//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'add_category_request.g.dart';

/// AddCategoryRequest
///
/// Properties:
/// * [name] - 1 to 50 characters, unique in the group ignoring case.
/// * [icon] - See `CategoryResponse.icon`; left out for the tag. Servers before 0.1.0-rc.15 refuse it.
@BuiltValue()
abstract class AddCategoryRequest
    implements Built<AddCategoryRequest, AddCategoryRequestBuilder> {
  /// 1 to 50 characters, unique in the group ignoring case.
  @BuiltValueField(wireName: r'name')
  String get name;

  /// See `CategoryResponse.icon`; left out for the tag. Servers before 0.1.0-rc.15 refuse it.
  @BuiltValueField(wireName: r'icon')
  String? get icon;

  AddCategoryRequest._();

  factory AddCategoryRequest([void updates(AddCategoryRequestBuilder b)]) =
      _$AddCategoryRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AddCategoryRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AddCategoryRequest> get serializer =>
      _$AddCategoryRequestSerializer();
}

class _$AddCategoryRequestSerializer
    implements PrimitiveSerializer<AddCategoryRequest> {
  @override
  final Iterable<Type> types = const [AddCategoryRequest, _$AddCategoryRequest];

  @override
  final String wireName = r'AddCategoryRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AddCategoryRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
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
  }

  @override
  Object serialize(
    Serializers serializers,
    AddCategoryRequest object, {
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
    required AddCategoryRequestBuilder result,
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
        case r'icon':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.icon = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AddCategoryRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AddCategoryRequestBuilder();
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
