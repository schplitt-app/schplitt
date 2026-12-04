//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'add_placeholder_request.g.dart';

/// AddPlaceholderRequest
///
/// Properties:
/// * [displayName] - 1 to 100 characters.
@BuiltValue()
abstract class AddPlaceholderRequest
    implements Built<AddPlaceholderRequest, AddPlaceholderRequestBuilder> {
  /// 1 to 100 characters.
  @BuiltValueField(wireName: r'displayName')
  String get displayName;

  AddPlaceholderRequest._();

  factory AddPlaceholderRequest([
    void updates(AddPlaceholderRequestBuilder b),
  ]) = _$AddPlaceholderRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AddPlaceholderRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AddPlaceholderRequest> get serializer =>
      _$AddPlaceholderRequestSerializer();
}

class _$AddPlaceholderRequestSerializer
    implements PrimitiveSerializer<AddPlaceholderRequest> {
  @override
  final Iterable<Type> types = const [
    AddPlaceholderRequest,
    _$AddPlaceholderRequest,
  ];

  @override
  final String wireName = r'AddPlaceholderRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AddPlaceholderRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'displayName';
    yield serializers.serialize(
      object.displayName,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AddPlaceholderRequest object, {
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
    required AddPlaceholderRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'displayName':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.displayName = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AddPlaceholderRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AddPlaceholderRequestBuilder();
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
