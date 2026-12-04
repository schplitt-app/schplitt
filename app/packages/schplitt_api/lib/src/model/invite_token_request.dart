//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'invite_token_request.g.dart';

/// InviteTokenRequest
///
/// Properties:
/// * [token] - The part of the link after `#`.
@BuiltValue()
abstract class InviteTokenRequest
    implements Built<InviteTokenRequest, InviteTokenRequestBuilder> {
  /// The part of the link after `#`.
  @BuiltValueField(wireName: r'token')
  String get token;

  InviteTokenRequest._();

  factory InviteTokenRequest([void updates(InviteTokenRequestBuilder b)]) =
      _$InviteTokenRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(InviteTokenRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<InviteTokenRequest> get serializer =>
      _$InviteTokenRequestSerializer();
}

class _$InviteTokenRequestSerializer
    implements PrimitiveSerializer<InviteTokenRequest> {
  @override
  final Iterable<Type> types = const [InviteTokenRequest, _$InviteTokenRequest];

  @override
  final String wireName = r'InviteTokenRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    InviteTokenRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'token';
    yield serializers.serialize(
      object.token,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    InviteTokenRequest object, {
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
    required InviteTokenRequestBuilder result,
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
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  InviteTokenRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = InviteTokenRequestBuilder();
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
