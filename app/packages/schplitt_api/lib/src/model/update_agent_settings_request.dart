//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/agent_access_dto.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'update_agent_settings_request.g.dart';

/// UpdateAgentSettingsRequest
///
/// Properties:
/// * [access]
@BuiltValue()
abstract class UpdateAgentSettingsRequest
    implements
        Built<UpdateAgentSettingsRequest, UpdateAgentSettingsRequestBuilder> {
  @BuiltValueField(wireName: r'access')
  AgentAccessDto get access;
  // enum accessEnum {  none,  read,  add,  editOwn,  editAll,  };

  UpdateAgentSettingsRequest._();

  factory UpdateAgentSettingsRequest([
    void updates(UpdateAgentSettingsRequestBuilder b),
  ]) = _$UpdateAgentSettingsRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(UpdateAgentSettingsRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<UpdateAgentSettingsRequest> get serializer =>
      _$UpdateAgentSettingsRequestSerializer();
}

class _$UpdateAgentSettingsRequestSerializer
    implements PrimitiveSerializer<UpdateAgentSettingsRequest> {
  @override
  final Iterable<Type> types = const [
    UpdateAgentSettingsRequest,
    _$UpdateAgentSettingsRequest,
  ];

  @override
  final String wireName = r'UpdateAgentSettingsRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    UpdateAgentSettingsRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'access';
    yield serializers.serialize(
      object.access,
      specifiedType: const FullType(AgentAccessDto),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    UpdateAgentSettingsRequest object, {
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
    required UpdateAgentSettingsRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'access':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(AgentAccessDto),
          ) as AgentAccessDto;
          result.access = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  UpdateAgentSettingsRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = UpdateAgentSettingsRequestBuilder();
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
