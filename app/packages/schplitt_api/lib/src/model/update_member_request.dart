//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/member_role.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'update_member_request.g.dart';

/// Fields left out stay as they are.
///
/// Properties:
/// * [version] - The version the change is based on.
/// * [displayName] - Only for placeholders.
/// * [role] - Only owners change roles, and only for members with an account.
@BuiltValue()
abstract class UpdateMemberRequest
    implements Built<UpdateMemberRequest, UpdateMemberRequestBuilder> {
  /// The version the change is based on.
  @BuiltValueField(wireName: r'version')
  int get version;

  /// Only for placeholders.
  @BuiltValueField(wireName: r'displayName')
  String? get displayName;

  /// Only owners change roles, and only for members with an account.
  @BuiltValueField(wireName: r'role')
  MemberRole? get role;
  // enum roleEnum {  owner,  member,  };

  UpdateMemberRequest._();

  factory UpdateMemberRequest([void updates(UpdateMemberRequestBuilder b)]) =
      _$UpdateMemberRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(UpdateMemberRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<UpdateMemberRequest> get serializer =>
      _$UpdateMemberRequestSerializer();
}

class _$UpdateMemberRequestSerializer
    implements PrimitiveSerializer<UpdateMemberRequest> {
  @override
  final Iterable<Type> types = const [
    UpdateMemberRequest,
    _$UpdateMemberRequest,
  ];

  @override
  final String wireName = r'UpdateMemberRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    UpdateMemberRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
    if (object.displayName != null) {
      yield r'displayName';
      yield serializers.serialize(
        object.displayName,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.role != null) {
      yield r'role';
      yield serializers.serialize(
        object.role,
        specifiedType: const FullType.nullable(MemberRole),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    UpdateMemberRequest object, {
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
    required UpdateMemberRequestBuilder result,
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
        case r'displayName':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.displayName = valueDes;
          break;
        case r'role':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(MemberRole),
          ) as MemberRole?;
          if (valueDes == null) continue;
          result.role = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  UpdateMemberRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = UpdateMemberRequestBuilder();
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
