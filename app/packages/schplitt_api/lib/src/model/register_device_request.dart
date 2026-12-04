//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/web_push_keys_request.dart';
import 'package:schplitt_api/src/model/transport_dto.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'register_device_request.g.dart';

/// RegisterDeviceRequest
///
/// Properties:
/// * [transport]
/// * [token] - The FCM or APNs token, or the UnifiedPush endpoint (an HTTPS URL).
/// * [webPushKeys] - Only and always for `unifiedpush`.
@BuiltValue()
abstract class RegisterDeviceRequest
    implements Built<RegisterDeviceRequest, RegisterDeviceRequestBuilder> {
  @BuiltValueField(wireName: r'transport')
  TransportDto get transport;
  // enum transportEnum {  fcm,  apns,  apns_sandbox,  unifiedpush,  };

  /// The FCM or APNs token, or the UnifiedPush endpoint (an HTTPS URL).
  @BuiltValueField(wireName: r'token')
  String get token;

  /// Only and always for `unifiedpush`.
  @BuiltValueField(wireName: r'webPushKeys')
  WebPushKeysRequest? get webPushKeys;

  RegisterDeviceRequest._();

  factory RegisterDeviceRequest([
    void updates(RegisterDeviceRequestBuilder b),
  ]) = _$RegisterDeviceRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(RegisterDeviceRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<RegisterDeviceRequest> get serializer =>
      _$RegisterDeviceRequestSerializer();
}

class _$RegisterDeviceRequestSerializer
    implements PrimitiveSerializer<RegisterDeviceRequest> {
  @override
  final Iterable<Type> types = const [
    RegisterDeviceRequest,
    _$RegisterDeviceRequest,
  ];

  @override
  final String wireName = r'RegisterDeviceRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    RegisterDeviceRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'transport';
    yield serializers.serialize(
      object.transport,
      specifiedType: const FullType(TransportDto),
    );
    yield r'token';
    yield serializers.serialize(
      object.token,
      specifiedType: const FullType(String),
    );
    if (object.webPushKeys != null) {
      yield r'webPushKeys';
      yield serializers.serialize(
        object.webPushKeys,
        specifiedType: const FullType.nullable(WebPushKeysRequest),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    RegisterDeviceRequest object, {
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
    required RegisterDeviceRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'transport':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(TransportDto),
          ) as TransportDto;
          result.transport = valueDes;
          break;
        case r'token':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.token = valueDes;
          break;
        case r'webPushKeys':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(WebPushKeysRequest),
          ) as WebPushKeysRequest?;
          if (valueDes == null) continue;
          result.webPushKeys.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  RegisterDeviceRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = RegisterDeviceRequestBuilder();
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
