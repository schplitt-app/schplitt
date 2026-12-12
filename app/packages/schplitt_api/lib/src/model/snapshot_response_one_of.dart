//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/agent_access_dto.dart';
import 'package:schplitt_api/src/model/group_snapshot_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'snapshot_response_one_of.g.dart';

/// SnapshotResponseOneOf
///
/// Properties:
/// * [name]
/// * [baseCurrency]
/// * [membersCanInvite]
/// * [membersCanManageMembers]
/// * [membersCanEditAllEntries]
/// * [aiAccess] - Servers before 0.1.0-rc.11 leave it out; read it as `editAll`.
/// * [type]
@BuiltValue()
abstract class SnapshotResponseOneOf
    implements
        GroupSnapshotResponse,
        Built<SnapshotResponseOneOf, SnapshotResponseOneOfBuilder> {
  @BuiltValueField(wireName: r'type')
  SnapshotResponseOneOfTypeEnum get type;
  // enum typeEnum {  group,  };

  SnapshotResponseOneOf._();

  factory SnapshotResponseOneOf([
    void updates(SnapshotResponseOneOfBuilder b),
  ]) = _$SnapshotResponseOneOf;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SnapshotResponseOneOfBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SnapshotResponseOneOf> get serializer =>
      _$SnapshotResponseOneOfSerializer();
}

class _$SnapshotResponseOneOfSerializer
    implements PrimitiveSerializer<SnapshotResponseOneOf> {
  @override
  final Iterable<Type> types = const [
    SnapshotResponseOneOf,
    _$SnapshotResponseOneOf,
  ];

  @override
  final String wireName = r'SnapshotResponseOneOf';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SnapshotResponseOneOf object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    if (object.aiAccess != null) {
      yield r'aiAccess';
      yield serializers.serialize(
        object.aiAccess,
        specifiedType: const FullType.nullable(AgentAccessDto),
      );
    }
    yield r'membersCanManageMembers';
    yield serializers.serialize(
      object.membersCanManageMembers,
      specifiedType: const FullType(bool),
    );
    yield r'name';
    yield serializers.serialize(
      object.name,
      specifiedType: const FullType(String),
    );
    yield r'type';
    yield serializers.serialize(
      object.type,
      specifiedType: const FullType(SnapshotResponseOneOfTypeEnum),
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
    yield r'membersCanEditAllEntries';
    yield serializers.serialize(
      object.membersCanEditAllEntries,
      specifiedType: const FullType(bool),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SnapshotResponseOneOf object, {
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
    required SnapshotResponseOneOfBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'aiAccess':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(AgentAccessDto),
          ) as AgentAccessDto?;
          if (valueDes == null) continue;
          result.aiAccess = valueDes;
          break;
        case r'membersCanManageMembers':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.membersCanManageMembers = valueDes;
          break;
        case r'name':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.name = valueDes;
          break;
        case r'type':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SnapshotResponseOneOfTypeEnum),
          ) as SnapshotResponseOneOfTypeEnum;
          result.type = valueDes;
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
        case r'membersCanEditAllEntries':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.membersCanEditAllEntries = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SnapshotResponseOneOf deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SnapshotResponseOneOfBuilder();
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

class SnapshotResponseOneOfTypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'group')
  static const SnapshotResponseOneOfTypeEnum group =
      _$snapshotResponseOneOfTypeEnum_group;

  static Serializer<SnapshotResponseOneOfTypeEnum> get serializer =>
      _$snapshotResponseOneOfTypeEnumSerializer;

  const SnapshotResponseOneOfTypeEnum._(String name) : super(name);

  static BuiltSet<SnapshotResponseOneOfTypeEnum> get values =>
      _$snapshotResponseOneOfTypeEnumValues;
  static SnapshotResponseOneOfTypeEnum valueOf(String name) =>
      _$snapshotResponseOneOfTypeEnumValueOf(name);
}
