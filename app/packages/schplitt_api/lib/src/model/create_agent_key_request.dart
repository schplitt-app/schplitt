//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'create_agent_key_request.g.dart';

/// CreateAgentKeyRequest
///
/// Properties:
/// * [name] - 1 to 100 characters, to tell the keys apart.
/// * [days] - 1 to 365; 90 if left out.
@BuiltValue()
abstract class CreateAgentKeyRequest
    implements Built<CreateAgentKeyRequest, CreateAgentKeyRequestBuilder> {
  /// 1 to 100 characters, to tell the keys apart.
  @BuiltValueField(wireName: r'name')
  String get name;

  /// 1 to 365; 90 if left out.
  @BuiltValueField(wireName: r'days')
  int? get days;

  CreateAgentKeyRequest._();

  factory CreateAgentKeyRequest([
    void updates(CreateAgentKeyRequestBuilder b),
  ]) = _$CreateAgentKeyRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CreateAgentKeyRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CreateAgentKeyRequest> get serializer =>
      _$CreateAgentKeyRequestSerializer();
}

class _$CreateAgentKeyRequestSerializer
    implements PrimitiveSerializer<CreateAgentKeyRequest> {
  @override
  final Iterable<Type> types = const [
    CreateAgentKeyRequest,
    _$CreateAgentKeyRequest,
  ];

  @override
  final String wireName = r'CreateAgentKeyRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CreateAgentKeyRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'name';
    yield serializers.serialize(
      object.name,
      specifiedType: const FullType(String),
    );
    if (object.days != null) {
      yield r'days';
      yield serializers.serialize(
        object.days,
        specifiedType: const FullType.nullable(int),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    CreateAgentKeyRequest object, {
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
    required CreateAgentKeyRequestBuilder result,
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
        case r'days':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(int),
          ) as int?;
          if (valueDes == null) continue;
          result.days = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CreateAgentKeyRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CreateAgentKeyRequestBuilder();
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
