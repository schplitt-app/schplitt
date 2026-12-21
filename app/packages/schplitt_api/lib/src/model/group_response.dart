//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/agent_access_dto.dart';
import 'package:schplitt_api/src/model/permissions.dart';
import 'package:schplitt_api/src/model/member_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'group_response.g.dart';

/// A group with its members, as the signed-in user sees it.
///
/// Properties:
/// * [id]
/// * [name]
/// * [baseCurrency]
/// * [permissions]
/// * [aiAccess] - How far the members' AI agents may go in the group (ADR 0012): the MCP endpoint and system assistants' app actions. Each member's own limit may lower it further. Servers before 0.1.0-rc.11 leave it out; read it as `add`.
/// * [builtInCategoriesDeletable] - `true`: those who may edit all entries may also delete built-in categories, and own categories have an icon. Servers before 0.1.0-rc.15 leave it out and refuse both.
/// * [version] - Send it back when changing or deleting the group.
/// * [me] - The signed-in user's own member.
/// * [members] - Current members, and removed members who still pay or share in an expense or payment (`removed: true`), ordered by ID.
@BuiltValue()
abstract class GroupResponse
    implements Built<GroupResponse, GroupResponseBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'name')
  String get name;

  @BuiltValueField(wireName: r'baseCurrency')
  String get baseCurrency;

  @BuiltValueField(wireName: r'permissions')
  Permissions get permissions;

  /// How far the members' AI agents may go in the group (ADR 0012): the MCP endpoint and system assistants' app actions. Each member's own limit may lower it further. Servers before 0.1.0-rc.11 leave it out; read it as `add`.
  @BuiltValueField(wireName: r'aiAccess')
  AgentAccessDto? get aiAccess;
  // enum aiAccessEnum {  none,  read,  add,  editOwn,  editAll,  };

  /// `true`: those who may edit all entries may also delete built-in categories, and own categories have an icon. Servers before 0.1.0-rc.15 leave it out and refuse both.
  @BuiltValueField(wireName: r'builtInCategoriesDeletable')
  bool? get builtInCategoriesDeletable;

  /// Send it back when changing or deleting the group.
  @BuiltValueField(wireName: r'version')
  int get version;

  /// The signed-in user's own member.
  @BuiltValueField(wireName: r'me')
  String get me;

  /// Current members, and removed members who still pay or share in an expense or payment (`removed: true`), ordered by ID.
  @BuiltValueField(wireName: r'members')
  BuiltList<MemberResponse> get members;

  GroupResponse._();

  factory GroupResponse([void updates(GroupResponseBuilder b)]) =
      _$GroupResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(GroupResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<GroupResponse> get serializer =>
      _$GroupResponseSerializer();
}

class _$GroupResponseSerializer implements PrimitiveSerializer<GroupResponse> {
  @override
  final Iterable<Type> types = const [GroupResponse, _$GroupResponse];

  @override
  final String wireName = r'GroupResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    GroupResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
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
    yield r'permissions';
    yield serializers.serialize(
      object.permissions,
      specifiedType: const FullType(Permissions),
    );
    if (object.aiAccess != null) {
      yield r'aiAccess';
      yield serializers.serialize(
        object.aiAccess,
        specifiedType: const FullType.nullable(AgentAccessDto),
      );
    }
    if (object.builtInCategoriesDeletable != null) {
      yield r'builtInCategoriesDeletable';
      yield serializers.serialize(
        object.builtInCategoriesDeletable,
        specifiedType: const FullType.nullable(bool),
      );
    }
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
    yield r'me';
    yield serializers.serialize(
      object.me,
      specifiedType: const FullType(String),
    );
    yield r'members';
    yield serializers.serialize(
      object.members,
      specifiedType: const FullType(BuiltList, [FullType(MemberResponse)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    GroupResponse object, {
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
    required GroupResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.id = valueDes;
          break;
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
        case r'permissions':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(Permissions),
          ) as Permissions;
          result.permissions.replace(valueDes);
          break;
        case r'aiAccess':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(AgentAccessDto),
          ) as AgentAccessDto?;
          if (valueDes == null) continue;
          result.aiAccess = valueDes;
          break;
        case r'builtInCategoriesDeletable':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(bool),
          ) as bool?;
          if (valueDes == null) continue;
          result.builtInCategoriesDeletable = valueDes;
          break;
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
          break;
        case r'me':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.me = valueDes;
          break;
        case r'members':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(MemberResponse),
            ]),
          ) as BuiltList<MemberResponse>;
          result.members.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  GroupResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = GroupResponseBuilder();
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
