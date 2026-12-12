//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/agent_key_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'created_agent_key_response.g.dart';

/// The new key, with the key itself, which is shown only this once.
///
/// Properties:
/// * [key]
/// * [token] - Send it as `Authorization: Bearer <token>` to the MCP endpoint.
@BuiltValue()
abstract class CreatedAgentKeyResponse
    implements Built<CreatedAgentKeyResponse, CreatedAgentKeyResponseBuilder> {
  @BuiltValueField(wireName: r'key')
  AgentKeyResponse get key;

  /// Send it as `Authorization: Bearer <token>` to the MCP endpoint.
  @BuiltValueField(wireName: r'token')
  String get token;

  CreatedAgentKeyResponse._();

  factory CreatedAgentKeyResponse([
    void updates(CreatedAgentKeyResponseBuilder b),
  ]) = _$CreatedAgentKeyResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CreatedAgentKeyResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CreatedAgentKeyResponse> get serializer =>
      _$CreatedAgentKeyResponseSerializer();
}

class _$CreatedAgentKeyResponseSerializer
    implements PrimitiveSerializer<CreatedAgentKeyResponse> {
  @override
  final Iterable<Type> types = const [
    CreatedAgentKeyResponse,
    _$CreatedAgentKeyResponse,
  ];

  @override
  final String wireName = r'CreatedAgentKeyResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CreatedAgentKeyResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'key';
    yield serializers.serialize(
      object.key,
      specifiedType: const FullType(AgentKeyResponse),
    );
    yield r'token';
    yield serializers.serialize(
      object.token,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    CreatedAgentKeyResponse object, {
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
    required CreatedAgentKeyResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'key':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(AgentKeyResponse),
          ) as AgentKeyResponse;
          result.key.replace(valueDes);
          break;
        case r'token':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.token = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CreatedAgentKeyResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CreatedAgentKeyResponseBuilder();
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
