//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/agent_access_dto.dart';
import 'package:schplitt_api/src/model/permissions.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'update_group_request.g.dart';

/// Fields left out stay as they are.
///
/// Properties:
/// * [version] - The version the change is based on.
/// * [name]
/// * [baseCurrency]
/// * [permissions]
/// * [aiAccess] - Owners only, like the permissions.
@BuiltValue()
abstract class UpdateGroupRequest
    implements Built<UpdateGroupRequest, UpdateGroupRequestBuilder> {
  /// The version the change is based on.
  @BuiltValueField(wireName: r'version')
  int get version;

  @BuiltValueField(wireName: r'name')
  String? get name;

  @BuiltValueField(wireName: r'baseCurrency')
  String? get baseCurrency;

  @BuiltValueField(wireName: r'permissions')
  Permissions? get permissions;

  /// Owners only, like the permissions.
  @BuiltValueField(wireName: r'aiAccess')
  AgentAccessDto? get aiAccess;
  // enum aiAccessEnum {  none,  read,  add,  editOwn,  editAll,  };

  UpdateGroupRequest._();

  factory UpdateGroupRequest([void updates(UpdateGroupRequestBuilder b)]) =
      _$UpdateGroupRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(UpdateGroupRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<UpdateGroupRequest> get serializer =>
      _$UpdateGroupRequestSerializer();
}

class _$UpdateGroupRequestSerializer
    implements PrimitiveSerializer<UpdateGroupRequest> {
  @override
  final Iterable<Type> types = const [UpdateGroupRequest, _$UpdateGroupRequest];

  @override
  final String wireName = r'UpdateGroupRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    UpdateGroupRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
    if (object.name != null) {
      yield r'name';
      yield serializers.serialize(
        object.name,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.baseCurrency != null) {
      yield r'baseCurrency';
      yield serializers.serialize(
        object.baseCurrency,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.permissions != null) {
      yield r'permissions';
      yield serializers.serialize(
        object.permissions,
        specifiedType: const FullType.nullable(Permissions),
      );
    }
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
    UpdateGroupRequest object, {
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
    required UpdateGroupRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
          break;
        case r'name':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.name = valueDes;
          break;
        case r'baseCurrency':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.baseCurrency = valueDes;
          break;
        case r'permissions':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(Permissions),
          ) as Permissions?;
          if (valueDes == null) continue;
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
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  UpdateGroupRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = UpdateGroupRequestBuilder();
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
