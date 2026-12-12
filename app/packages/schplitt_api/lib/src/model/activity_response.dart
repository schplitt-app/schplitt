//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/activity_field_dto.dart';
import 'package:schplitt_api/src/model/snapshot_response.dart';
import 'package:schplitt_api/src/model/activity_agent_response.dart';
import 'package:schplitt_api/src/model/activity_event_dto.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'activity_response.g.dart';

/// One change in the group.
///
/// Properties:
/// * [id]
/// * [at]
/// * [actorId] - The member who acted, also if they left since; `null` if nobody did, such as a placeholder added by an account deleted since.
/// * [agent] - The AI app or agent key the actor made the change through (ADR 0012); `null` if they made it themselves.
/// * [event]
/// * [objectId] - The group, member, category, expense or payment, by `after.type`.
/// * [before] - The state before the change; `null` for objects created and for the first change of objects older than the log.
/// * [after] - The state after the change; for deletions, as it was deleted.
/// * [changes] - For `changed` and `joined`: the fields that differ from `before`. A new amount spread over the same people is `amount` only.
@BuiltValue()
abstract class ActivityResponse
    implements Built<ActivityResponse, ActivityResponseBuilder> {
  @BuiltValueField(wireName: r'id')
  int get id;

  @BuiltValueField(wireName: r'at')
  DateTime get at;

  /// The member who acted, also if they left since; `null` if nobody did, such as a placeholder added by an account deleted since.
  @BuiltValueField(wireName: r'actorId')
  String? get actorId;

  /// The AI app or agent key the actor made the change through (ADR 0012); `null` if they made it themselves.
  @BuiltValueField(wireName: r'agent')
  ActivityAgentResponse? get agent;

  @BuiltValueField(wireName: r'event')
  ActivityEventDto get event;
  // enum eventEnum {  created,  changed,  deleted,  added,  joined,  left,  removed,  account_deleted,  };

  /// The group, member, category, expense or payment, by `after.type`.
  @BuiltValueField(wireName: r'objectId')
  String get objectId;

  /// The state before the change; `null` for objects created and for the first change of objects older than the log.
  @BuiltValueField(wireName: r'before')
  SnapshotResponse? get before;

  /// The state after the change; for deletions, as it was deleted.
  @BuiltValueField(wireName: r'after')
  SnapshotResponse get after;

  /// For `changed` and `joined`: the fields that differ from `before`. A new amount spread over the same people is `amount` only.
  @BuiltValueField(wireName: r'changes')
  BuiltList<ActivityFieldDto> get changes;

  ActivityResponse._();

  factory ActivityResponse([void updates(ActivityResponseBuilder b)]) =
      _$ActivityResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ActivityResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ActivityResponse> get serializer =>
      _$ActivityResponseSerializer();
}

class _$ActivityResponseSerializer
    implements PrimitiveSerializer<ActivityResponse> {
  @override
  final Iterable<Type> types = const [ActivityResponse, _$ActivityResponse];

  @override
  final String wireName = r'ActivityResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ActivityResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(object.id, specifiedType: const FullType(int));
    yield r'at';
    yield serializers.serialize(
      object.at,
      specifiedType: const FullType(DateTime),
    );
    if (object.actorId != null) {
      yield r'actorId';
      yield serializers.serialize(
        object.actorId,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.agent != null) {
      yield r'agent';
      yield serializers.serialize(
        object.agent,
        specifiedType: const FullType.nullable(ActivityAgentResponse),
      );
    }
    yield r'event';
    yield serializers.serialize(
      object.event,
      specifiedType: const FullType(ActivityEventDto),
    );
    yield r'objectId';
    yield serializers.serialize(
      object.objectId,
      specifiedType: const FullType(String),
    );
    if (object.before != null) {
      yield r'before';
      yield serializers.serialize(
        object.before,
        specifiedType: const FullType.nullable(SnapshotResponse),
      );
    }
    yield r'after';
    yield serializers.serialize(
      object.after,
      specifiedType: const FullType(SnapshotResponse),
    );
    yield r'changes';
    yield serializers.serialize(
      object.changes,
      specifiedType: const FullType(BuiltList, [FullType(ActivityFieldDto)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    ActivityResponse object, {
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
    required ActivityResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.id = valueDes;
          break;
        case r'at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.at = valueDes;
          break;
        case r'actorId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.actorId = valueDes;
          break;
        case r'agent':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(ActivityAgentResponse),
          ) as ActivityAgentResponse?;
          if (valueDes == null) continue;
          result.agent.replace(valueDes);
          break;
        case r'event':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(ActivityEventDto),
          ) as ActivityEventDto;
          result.event = valueDes;
          break;
        case r'objectId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.objectId = valueDes;
          break;
        case r'before':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(SnapshotResponse),
          ) as SnapshotResponse?;
          if (valueDes == null) continue;
          result.before.replace(valueDes);
          break;
        case r'after':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SnapshotResponse),
          ) as SnapshotResponse;
          result.after.replace(valueDes);
          break;
        case r'changes':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(ActivityFieldDto),
            ]),
          ) as BuiltList<ActivityFieldDto>;
          result.changes.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ActivityResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ActivityResponseBuilder();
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
