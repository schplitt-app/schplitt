//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/new_category_request.dart';
import 'package:schplitt_api/src/model/agent_access_dto.dart';
import 'package:schplitt_api/src/model/permissions.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'create_group_request.g.dart';

/// CreateGroupRequest
///
/// Properties:
/// * [id] - An ID (UUID version 7) for a group the app made on the device (ADR 0007); the server picks one if it is left out.
/// * [memberId] - An ID for the creator's member, chosen like `id`.
/// * [name] - 1 to 100 characters.
/// * [baseCurrency] - ISO 4217 code; it cannot change once the group has expenses or payments.
/// * [permissions] - Defaults to everything allowed.
/// * [aiAccess] - Defaults to `add`: agents read and record, but change nothing.
/// * [categories] - The categories of a group the app made on the device, with their IDs; left out, the group gets the host's categories in the user's language. Servers before 0.1.0-rc.15 refuse it.
@BuiltValue()
abstract class CreateGroupRequest
    implements Built<CreateGroupRequest, CreateGroupRequestBuilder> {
  /// An ID (UUID version 7) for a group the app made on the device (ADR 0007); the server picks one if it is left out.
  @BuiltValueField(wireName: r'id')
  String? get id;

  /// An ID for the creator's member, chosen like `id`.
  @BuiltValueField(wireName: r'memberId')
  String? get memberId;

  /// 1 to 100 characters.
  @BuiltValueField(wireName: r'name')
  String get name;

  /// ISO 4217 code; it cannot change once the group has expenses or payments.
  @BuiltValueField(wireName: r'baseCurrency')
  String get baseCurrency;

  /// Defaults to everything allowed.
  @BuiltValueField(wireName: r'permissions')
  Permissions? get permissions;

  /// Defaults to `add`: agents read and record, but change nothing.
  @BuiltValueField(wireName: r'aiAccess')
  AgentAccessDto? get aiAccess;
  // enum aiAccessEnum {  none,  read,  add,  editOwn,  editAll,  };

  /// The categories of a group the app made on the device, with their IDs; left out, the group gets the host's categories in the user's language. Servers before 0.1.0-rc.15 refuse it.
  @BuiltValueField(wireName: r'categories')
  BuiltList<NewCategoryRequest>? get categories;

  CreateGroupRequest._();

  factory CreateGroupRequest([void updates(CreateGroupRequestBuilder b)]) =
      _$CreateGroupRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CreateGroupRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CreateGroupRequest> get serializer =>
      _$CreateGroupRequestSerializer();
}

class _$CreateGroupRequestSerializer
    implements PrimitiveSerializer<CreateGroupRequest> {
  @override
  final Iterable<Type> types = const [CreateGroupRequest, _$CreateGroupRequest];

  @override
  final String wireName = r'CreateGroupRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CreateGroupRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    if (object.id != null) {
      yield r'id';
      yield serializers.serialize(
        object.id,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.memberId != null) {
      yield r'memberId';
      yield serializers.serialize(
        object.memberId,
        specifiedType: const FullType.nullable(String),
      );
    }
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
    if (object.categories != null) {
      yield r'categories';
      yield serializers.serialize(
        object.categories,
        specifiedType: const FullType.nullable(BuiltList, [
          FullType(NewCategoryRequest),
        ]),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    CreateGroupRequest object, {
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
    required CreateGroupRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.id = valueDes;
          break;
        case r'memberId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.memberId = valueDes;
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
        case r'categories':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(BuiltList, [
              FullType(NewCategoryRequest),
            ]),
          ) as BuiltList<NewCategoryRequest>?;
          if (valueDes == null) continue;
          result.categories.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CreateGroupRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CreateGroupRequestBuilder();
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
