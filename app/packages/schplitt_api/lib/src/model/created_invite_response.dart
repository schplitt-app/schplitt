//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/invite_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'created_invite_response.g.dart';

/// CreatedInviteResponse
///
/// Properties:
/// * [token] - The secret for the link `<server>/invite#<token>`. It cannot be read again; keep it out of logs and URLs sent to servers.
/// * [invite]
@BuiltValue()
abstract class CreatedInviteResponse
    implements Built<CreatedInviteResponse, CreatedInviteResponseBuilder> {
  /// The secret for the link `<server>/invite#<token>`. It cannot be read again; keep it out of logs and URLs sent to servers.
  @BuiltValueField(wireName: r'token')
  String get token;

  @BuiltValueField(wireName: r'invite')
  InviteResponse get invite;

  CreatedInviteResponse._();

  factory CreatedInviteResponse([
    void updates(CreatedInviteResponseBuilder b),
  ]) = _$CreatedInviteResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CreatedInviteResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CreatedInviteResponse> get serializer =>
      _$CreatedInviteResponseSerializer();
}

class _$CreatedInviteResponseSerializer
    implements PrimitiveSerializer<CreatedInviteResponse> {
  @override
  final Iterable<Type> types = const [
    CreatedInviteResponse,
    _$CreatedInviteResponse,
  ];

  @override
  final String wireName = r'CreatedInviteResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CreatedInviteResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'token';
    yield serializers.serialize(
      object.token,
      specifiedType: const FullType(String),
    );
    yield r'invite';
    yield serializers.serialize(
      object.invite,
      specifiedType: const FullType(InviteResponse),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    CreatedInviteResponse object, {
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
    required CreatedInviteResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'token':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.token = valueDes;
          break;
        case r'invite':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(InviteResponse),
          ) as InviteResponse;
          result.invite.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CreatedInviteResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CreatedInviteResponseBuilder();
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
