//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'web_push_keys_request.g.dart';

/// The keys the UnifiedPush connector generated (RFC 8291).
///
/// Properties:
/// * [p256dh] - The device's P-256 public key, uncompressed, in base64url.
/// * [auth] - The device's 16-byte authentication secret, in base64url.
@BuiltValue()
abstract class WebPushKeysRequest
    implements Built<WebPushKeysRequest, WebPushKeysRequestBuilder> {
  /// The device's P-256 public key, uncompressed, in base64url.
  @BuiltValueField(wireName: r'p256dh')
  String get p256dh;

  /// The device's 16-byte authentication secret, in base64url.
  @BuiltValueField(wireName: r'auth')
  String get auth;

  WebPushKeysRequest._();

  factory WebPushKeysRequest([void updates(WebPushKeysRequestBuilder b)]) =
      _$WebPushKeysRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(WebPushKeysRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<WebPushKeysRequest> get serializer =>
      _$WebPushKeysRequestSerializer();
}

class _$WebPushKeysRequestSerializer
    implements PrimitiveSerializer<WebPushKeysRequest> {
  @override
  final Iterable<Type> types = const [WebPushKeysRequest, _$WebPushKeysRequest];

  @override
  final String wireName = r'WebPushKeysRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    WebPushKeysRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'p256dh';
    yield serializers.serialize(
      object.p256dh,
      specifiedType: const FullType(String),
    );
    yield r'auth';
    yield serializers.serialize(
      object.auth,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    WebPushKeysRequest object, {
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
    required WebPushKeysRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'p256dh':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.p256dh = valueDes;
          break;
        case r'auth':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.auth = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  WebPushKeysRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = WebPushKeysRequestBuilder();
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
