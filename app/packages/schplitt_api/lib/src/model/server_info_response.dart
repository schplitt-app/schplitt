//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'server_info_response.g.dart';

/// ServerInfoResponse
///
/// Properties:
/// * [version] - The server's version, for people to read; clients must not derive from it what the server can do.
@BuiltValue()
abstract class ServerInfoResponse
    implements Built<ServerInfoResponse, ServerInfoResponseBuilder> {
  /// The server's version, for people to read; clients must not derive from it what the server can do.
  @BuiltValueField(wireName: r'version')
  String get version;

  ServerInfoResponse._();

  factory ServerInfoResponse([void updates(ServerInfoResponseBuilder b)]) =
      _$ServerInfoResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ServerInfoResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ServerInfoResponse> get serializer =>
      _$ServerInfoResponseSerializer();
}

class _$ServerInfoResponseSerializer
    implements PrimitiveSerializer<ServerInfoResponse> {
  @override
  final Iterable<Type> types = const [ServerInfoResponse, _$ServerInfoResponse];

  @override
  final String wireName = r'ServerInfoResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ServerInfoResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    ServerInfoResponse object, {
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
    required ServerInfoResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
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
  ServerInfoResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ServerInfoResponseBuilder();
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
