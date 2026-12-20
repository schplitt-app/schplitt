//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'totp_app_response.g.dart';

/// TotpAppResponse
///
/// Properties:
/// * [id]
/// * [name] - The name the user gave it; `null` if none.
/// * [createdAt] - `null` if the provider does not say.
/// * [deletionParameters] - Parameters to add to an authorization request in which the provider asks the user whether to remove this app. The web app opens `/api/v1/auth/delete-totp?id=<id>` instead.
@BuiltValue()
abstract class TotpAppResponse
    implements Built<TotpAppResponse, TotpAppResponseBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  /// The name the user gave it; `null` if none.
  @BuiltValueField(wireName: r'name')
  String? get name;

  /// `null` if the provider does not say.
  @BuiltValueField(wireName: r'createdAt')
  DateTime? get createdAt;

  /// Parameters to add to an authorization request in which the provider asks the user whether to remove this app. The web app opens `/api/v1/auth/delete-totp?id=<id>` instead.
  @BuiltValueField(wireName: r'deletionParameters')
  BuiltMap<String, String> get deletionParameters;

  TotpAppResponse._();

  factory TotpAppResponse([void updates(TotpAppResponseBuilder b)]) =
      _$TotpAppResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(TotpAppResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<TotpAppResponse> get serializer =>
      _$TotpAppResponseSerializer();
}

class _$TotpAppResponseSerializer
    implements PrimitiveSerializer<TotpAppResponse> {
  @override
  final Iterable<Type> types = const [TotpAppResponse, _$TotpAppResponse];

  @override
  final String wireName = r'TotpAppResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    TotpAppResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'name';
    yield object.name == null
        ? null
        : serializers.serialize(
            object.name,
            specifiedType: const FullType.nullable(String),
          );
    yield r'createdAt';
    yield object.createdAt == null
        ? null
        : serializers.serialize(
            object.createdAt,
            specifiedType: const FullType.nullable(DateTime),
          );
    yield r'deletionParameters';
    yield serializers.serialize(
      object.deletionParameters,
      specifiedType: const FullType(BuiltMap, [
        FullType(String),
        FullType(String),
      ]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    TotpAppResponse object, {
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
    required TotpAppResponseBuilder result,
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
        case r'name':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.name = valueDes;
          break;
        case r'createdAt':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(DateTime),
          ) as DateTime?;
          if (valueDes == null) continue;
          result.createdAt = valueDes;
          break;
        case r'deletionParameters':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltMap, [
              FullType(String),
              FullType(String),
            ]),
          ) as BuiltMap<String, String>;
          result.deletionParameters.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  TotpAppResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = TotpAppResponseBuilder();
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
