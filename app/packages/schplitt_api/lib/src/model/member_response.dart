//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/member_role.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'member_response.g.dart';

/// MemberResponse
///
/// Properties:
/// * [id]
/// * [displayName] - A placeholder's own name, or the name from the user's account.
/// * [role]
/// * [placeholder] - A name only, for someone without an account.
/// * [removed] - Left or was removed, but still pays or shares in an expense or payment. Removed members have no access, and new expenses cannot name them; an expense that has one may keep them.
/// * [version] - Send it back when changing or removing the member.
@BuiltValue()
abstract class MemberResponse
    implements Built<MemberResponse, MemberResponseBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  /// A placeholder's own name, or the name from the user's account.
  @BuiltValueField(wireName: r'displayName')
  String get displayName;

  @BuiltValueField(wireName: r'role')
  MemberRole get role;
  // enum roleEnum {  owner,  member,  };

  /// A name only, for someone without an account.
  @BuiltValueField(wireName: r'placeholder')
  bool get placeholder;

  /// Left or was removed, but still pays or shares in an expense or payment. Removed members have no access, and new expenses cannot name them; an expense that has one may keep them.
  @BuiltValueField(wireName: r'removed')
  bool get removed;

  /// Send it back when changing or removing the member.
  @BuiltValueField(wireName: r'version')
  int get version;

  MemberResponse._();

  factory MemberResponse([void updates(MemberResponseBuilder b)]) =
      _$MemberResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MemberResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MemberResponse> get serializer =>
      _$MemberResponseSerializer();
}

class _$MemberResponseSerializer
    implements PrimitiveSerializer<MemberResponse> {
  @override
  final Iterable<Type> types = const [MemberResponse, _$MemberResponse];

  @override
  final String wireName = r'MemberResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MemberResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'displayName';
    yield serializers.serialize(
      object.displayName,
      specifiedType: const FullType(String),
    );
    yield r'role';
    yield serializers.serialize(
      object.role,
      specifiedType: const FullType(MemberRole),
    );
    yield r'placeholder';
    yield serializers.serialize(
      object.placeholder,
      specifiedType: const FullType(bool),
    );
    yield r'removed';
    yield serializers.serialize(
      object.removed,
      specifiedType: const FullType(bool),
    );
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    MemberResponse object, {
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
    required MemberResponseBuilder result,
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
        case r'displayName':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.displayName = valueDes;
          break;
        case r'role':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(MemberRole),
          ) as MemberRole;
          result.role = valueDes;
          break;
        case r'placeholder':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.placeholder = valueDes;
          break;
        case r'removed':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.removed = valueDes;
          break;
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  MemberResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MemberResponseBuilder();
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
