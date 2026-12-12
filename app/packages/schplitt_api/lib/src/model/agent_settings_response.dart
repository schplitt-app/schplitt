//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/agent_key_response.dart';
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/agent_access_dto.dart';
import 'package:schplitt_api/src/model/agent_app_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'agent_settings_response.g.dart';

/// What the user lets their AI agents do.
///
/// Properties:
/// * [access] - The user's own limit for all their agents; groups may set a lower one.
/// * [apps] - Newest first; pending ones wait for the user.
/// * [keys] - The keys that still work, newest first.
/// * [maxClients] - Most approved apps and working keys the user may have together (`MAX_AI_CLIENTS_PER_USER`, default 3); pending and refused apps do not count. Beyond it, approving and creating get 409 `too_many_ai_clients`.
@BuiltValue()
abstract class AgentSettingsResponse
    implements Built<AgentSettingsResponse, AgentSettingsResponseBuilder> {
  /// The user's own limit for all their agents; groups may set a lower one.
  @BuiltValueField(wireName: r'access')
  AgentAccessDto get access;
  // enum accessEnum {  none,  read,  add,  editOwn,  editAll,  };

  /// Newest first; pending ones wait for the user.
  @BuiltValueField(wireName: r'apps')
  BuiltList<AgentAppResponse> get apps;

  /// The keys that still work, newest first.
  @BuiltValueField(wireName: r'keys')
  BuiltList<AgentKeyResponse> get keys;

  /// Most approved apps and working keys the user may have together (`MAX_AI_CLIENTS_PER_USER`, default 3); pending and refused apps do not count. Beyond it, approving and creating get 409 `too_many_ai_clients`.
  @BuiltValueField(wireName: r'maxClients')
  int get maxClients;

  AgentSettingsResponse._();

  factory AgentSettingsResponse([
    void updates(AgentSettingsResponseBuilder b),
  ]) = _$AgentSettingsResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AgentSettingsResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AgentSettingsResponse> get serializer =>
      _$AgentSettingsResponseSerializer();
}

class _$AgentSettingsResponseSerializer
    implements PrimitiveSerializer<AgentSettingsResponse> {
  @override
  final Iterable<Type> types = const [
    AgentSettingsResponse,
    _$AgentSettingsResponse,
  ];

  @override
  final String wireName = r'AgentSettingsResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AgentSettingsResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'access';
    yield serializers.serialize(
      object.access,
      specifiedType: const FullType(AgentAccessDto),
    );
    yield r'apps';
    yield serializers.serialize(
      object.apps,
      specifiedType: const FullType(BuiltList, [FullType(AgentAppResponse)]),
    );
    yield r'keys';
    yield serializers.serialize(
      object.keys,
      specifiedType: const FullType(BuiltList, [FullType(AgentKeyResponse)]),
    );
    yield r'maxClients';
    yield serializers.serialize(
      object.maxClients,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AgentSettingsResponse object, {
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
    required AgentSettingsResponseBuilder result,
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
        case r'apps':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(AgentAppResponse),
            ]),
          ) as BuiltList<AgentAppResponse>;
          result.apps.replace(valueDes);
          break;
        case r'keys':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(AgentKeyResponse),
            ]),
          ) as BuiltList<AgentKeyResponse>;
          result.keys.replace(valueDes);
          break;
        case r'maxClients':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.maxClients = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AgentSettingsResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AgentSettingsResponseBuilder();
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
