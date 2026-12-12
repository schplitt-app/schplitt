//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/agent_access_dto.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'group_snapshot_response.g.dart';

/// The group's settings.
///
/// Properties:
/// * [name]
/// * [baseCurrency]
/// * [membersCanInvite]
/// * [membersCanManageMembers]
/// * [membersCanEditAllEntries]
/// * [aiAccess] - Servers before 0.1.0-rc.11 leave it out; read it as `editAll`.
@BuiltValue(instantiable: false)
abstract class GroupSnapshotResponse {
  @BuiltValueField(wireName: r'name')
  String get name;

  @BuiltValueField(wireName: r'baseCurrency')
  String get baseCurrency;

  @BuiltValueField(wireName: r'membersCanInvite')
  bool get membersCanInvite;

  @BuiltValueField(wireName: r'membersCanManageMembers')
  bool get membersCanManageMembers;

  @BuiltValueField(wireName: r'membersCanEditAllEntries')
  bool get membersCanEditAllEntries;

  /// Servers before 0.1.0-rc.11 leave it out; read it as `editAll`.
  @BuiltValueField(wireName: r'aiAccess')
  AgentAccessDto? get aiAccess;
  // enum aiAccessEnum {  none,  read,  add,  editOwn,  editAll,  };

  @BuiltValueSerializer(custom: true)
  static Serializer<GroupSnapshotResponse> get serializer =>
      _$GroupSnapshotResponseSerializer();
}

class _$GroupSnapshotResponseSerializer
    implements PrimitiveSerializer<GroupSnapshotResponse> {
  @override
  final Iterable<Type> types = const [GroupSnapshotResponse];

  @override
  final String wireName = r'GroupSnapshotResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    GroupSnapshotResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'name';
    yield serializers.serialize(
      object.name,
      specifiedType: const FullType(String),
    );
    yield r'baseCurrency';
    yield serializers.serialize(
      object.baseCurrency,
      specifiedType: const FullType(String),
    );
    yield r'membersCanInvite';
    yield serializers.serialize(
      object.membersCanInvite,
      specifiedType: const FullType(bool),
    );
    yield r'membersCanManageMembers';
    yield serializers.serialize(
      object.membersCanManageMembers,
      specifiedType: const FullType(bool),
    );
    yield r'membersCanEditAllEntries';
    yield serializers.serialize(
      object.membersCanEditAllEntries,
      specifiedType: const FullType(bool),
    );
    if (object.aiAccess != null) {
      yield r'aiAccess';
      yield serializers.serialize(
        object.aiAccess,
        specifiedType: const FullType.nullable(AgentAccessDto),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    GroupSnapshotResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  GroupSnapshotResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($GroupSnapshotResponse),
    ) as $GroupSnapshotResponse;
  }
}

/// a concrete implementation of [GroupSnapshotResponse], since [GroupSnapshotResponse] is not instantiable
@BuiltValue(instantiable: true)
abstract class $GroupSnapshotResponse
    implements
        GroupSnapshotResponse,
        Built<$GroupSnapshotResponse, $GroupSnapshotResponseBuilder> {
  $GroupSnapshotResponse._();

  factory $GroupSnapshotResponse([
    void Function($GroupSnapshotResponseBuilder)? updates,
  ]) = _$$GroupSnapshotResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($GroupSnapshotResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$GroupSnapshotResponse> get serializer =>
      _$$GroupSnapshotResponseSerializer();
}

class _$$GroupSnapshotResponseSerializer
    implements PrimitiveSerializer<$GroupSnapshotResponse> {
  @override
  final Iterable<Type> types = const [
    $GroupSnapshotResponse,
    _$$GroupSnapshotResponse,
  ];

  @override
  final String wireName = r'$GroupSnapshotResponse';

  @override
  Object serialize(
    Serializers serializers,
    $GroupSnapshotResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(GroupSnapshotResponse),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required GroupSnapshotResponseBuilder result,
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
        case r'baseCurrency':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.baseCurrency = valueDes;
          break;
        case r'membersCanInvite':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.membersCanInvite = valueDes;
          break;
        case r'membersCanManageMembers':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.membersCanManageMembers = valueDes;
          break;
        case r'membersCanEditAllEntries':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.membersCanEditAllEntries = valueDes;
          break;
        case r'aiAccess':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(AgentAccessDto),
          ) as AgentAccessDto?;
          if (valueDes == null) continue;
          result.aiAccess = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  $GroupSnapshotResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $GroupSnapshotResponseBuilder();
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
