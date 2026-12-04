//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'accept_invite_response.g.dart';

/// AcceptInviteResponse
///
/// Properties:
/// * [groupId]
/// * [memberId] - The user's member in the group.
/// * [joined] - `false` if the user was a member already; then nothing changed.
@BuiltValue()
abstract class AcceptInviteResponse
    implements Built<AcceptInviteResponse, AcceptInviteResponseBuilder> {
  @BuiltValueField(wireName: r'groupId')
  String get groupId;

  /// The user's member in the group.
  @BuiltValueField(wireName: r'memberId')
  String get memberId;

  /// `false` if the user was a member already; then nothing changed.
  @BuiltValueField(wireName: r'joined')
  bool get joined;

  AcceptInviteResponse._();

  factory AcceptInviteResponse([void updates(AcceptInviteResponseBuilder b)]) =
      _$AcceptInviteResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AcceptInviteResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AcceptInviteResponse> get serializer =>
      _$AcceptInviteResponseSerializer();
}

class _$AcceptInviteResponseSerializer
    implements PrimitiveSerializer<AcceptInviteResponse> {
  @override
  final Iterable<Type> types = const [
    AcceptInviteResponse,
    _$AcceptInviteResponse,
  ];

  @override
  final String wireName = r'AcceptInviteResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AcceptInviteResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'groupId';
    yield serializers.serialize(
      object.groupId,
      specifiedType: const FullType(String),
    );
    yield r'memberId';
    yield serializers.serialize(
      object.memberId,
      specifiedType: const FullType(String),
    );
    yield r'joined';
    yield serializers.serialize(
      object.joined,
      specifiedType: const FullType(bool),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AcceptInviteResponse object, {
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
    required AcceptInviteResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'groupId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.groupId = valueDes;
          break;
        case r'memberId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.memberId = valueDes;
          break;
        case r'joined':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.joined = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AcceptInviteResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AcceptInviteResponseBuilder();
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
