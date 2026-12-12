//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/activity_agent_kind_dto.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'activity_agent_response.g.dart';

/// The agent a change came through.
///
/// Properties:
/// * [kind]
/// * [name] - For apps: the name the actor approved, such as `Claude (claude.ai)`. The app chose it; show it as text.
@BuiltValue()
abstract class ActivityAgentResponse
    implements Built<ActivityAgentResponse, ActivityAgentResponseBuilder> {
  @BuiltValueField(wireName: r'kind')
  ActivityAgentKindDto get kind;
  // enum kindEnum {  app,  key,  };

  /// For apps: the name the actor approved, such as `Claude (claude.ai)`. The app chose it; show it as text.
  @BuiltValueField(wireName: r'name')
  String? get name;

  ActivityAgentResponse._();

  factory ActivityAgentResponse([
    void updates(ActivityAgentResponseBuilder b),
  ]) = _$ActivityAgentResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ActivityAgentResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ActivityAgentResponse> get serializer =>
      _$ActivityAgentResponseSerializer();
}

class _$ActivityAgentResponseSerializer
    implements PrimitiveSerializer<ActivityAgentResponse> {
  @override
  final Iterable<Type> types = const [
    ActivityAgentResponse,
    _$ActivityAgentResponse,
  ];

  @override
  final String wireName = r'ActivityAgentResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ActivityAgentResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'kind';
    yield serializers.serialize(
      object.kind,
      specifiedType: const FullType(ActivityAgentKindDto),
    );
    if (object.name != null) {
      yield r'name';
      yield serializers.serialize(
        object.name,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    ActivityAgentResponse object, {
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
    required ActivityAgentResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'kind':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(ActivityAgentKindDto),
          ) as ActivityAgentKindDto;
          result.kind = valueDes;
          break;
        case r'name':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.name = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ActivityAgentResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ActivityAgentResponseBuilder();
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
