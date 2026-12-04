//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/transport_dto.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'push_config_response.g.dart';

/// PushConfigResponse
///
/// Properties:
/// * [transports] - The transports this server delivers to. Devices of other transports may register but get no notifications.
/// * [vapidPublicKey] - The server's VAPID public key (RFC 8292): an uncompressed P-256 point in base64url without padding. UnifiedPush apps pass it to their distributor when they register. It never changes.
@BuiltValue()
abstract class PushConfigResponse
    implements Built<PushConfigResponse, PushConfigResponseBuilder> {
  /// The transports this server delivers to. Devices of other transports may register but get no notifications.
  @BuiltValueField(wireName: r'transports')
  BuiltList<TransportDto> get transports;

  /// The server's VAPID public key (RFC 8292): an uncompressed P-256 point in base64url without padding. UnifiedPush apps pass it to their distributor when they register. It never changes.
  @BuiltValueField(wireName: r'vapidPublicKey')
  String get vapidPublicKey;

  PushConfigResponse._();

  factory PushConfigResponse([void updates(PushConfigResponseBuilder b)]) =
      _$PushConfigResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(PushConfigResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<PushConfigResponse> get serializer =>
      _$PushConfigResponseSerializer();
}

class _$PushConfigResponseSerializer
    implements PrimitiveSerializer<PushConfigResponse> {
  @override
  final Iterable<Type> types = const [PushConfigResponse, _$PushConfigResponse];

  @override
  final String wireName = r'PushConfigResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    PushConfigResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'transports';
    yield serializers.serialize(
      object.transports,
      specifiedType: const FullType(BuiltList, [FullType(TransportDto)]),
    );
    yield r'vapidPublicKey';
    yield serializers.serialize(
      object.vapidPublicKey,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    PushConfigResponse object, {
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
    required PushConfigResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'transports':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(TransportDto)]),
          ) as BuiltList<TransportDto>;
          result.transports.replace(valueDes);
          break;
        case r'vapidPublicKey':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.vapidPublicKey = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  PushConfigResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = PushConfigResponseBuilder();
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
