//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'auth_config_response.g.dart';

/// AuthConfigResponse
///
/// Properties:
/// * [issuer] - The OIDC issuer. The app reads `<issuer>/.well-known/openid-configuration` and signs in there.
/// * [clientId] - The app's public client at the issuer.
/// * [scopes] - The scopes to request. `offline_access` keeps the app signed in while it is not used.
/// * [resourceIndicator] - Whether to send the server's own URL, as the app knows it, as `resource` (RFC 8707) when signing in, for providers that put it into the access token's `aud` that way (ADR 0002). The app checks `aud` either way (ADR 0002).
/// * [addPasskeyParameters] - Parameters to add to an authorization request that lets the user add a passkey at the provider. Left out if this server has not set that up; clients then do not offer it.
/// * [changePasswordParameters] - The same to change the password, or to set the first one.
/// * [changeEmailParameters] - The same to change the e-mail address.
/// * [addTotpParameters] - The same to add an authenticator app for one-time codes.
/// * [accountUrl] - The provider's own page to manage the account, for what the server offers no parameters for. Left out if the server names none.
@BuiltValue()
abstract class AuthConfigResponse
    implements Built<AuthConfigResponse, AuthConfigResponseBuilder> {
  /// The OIDC issuer. The app reads `<issuer>/.well-known/openid-configuration` and signs in there.
  @BuiltValueField(wireName: r'issuer')
  String get issuer;

  /// The app's public client at the issuer.
  @BuiltValueField(wireName: r'clientId')
  String get clientId;

  /// The scopes to request. `offline_access` keeps the app signed in while it is not used.
  @BuiltValueField(wireName: r'scopes')
  BuiltList<String> get scopes;

  /// Whether to send the server's own URL, as the app knows it, as `resource` (RFC 8707) when signing in, for providers that put it into the access token's `aud` that way (ADR 0002). The app checks `aud` either way (ADR 0002).
  @BuiltValueField(wireName: r'resourceIndicator')
  bool get resourceIndicator;

  /// Parameters to add to an authorization request that lets the user add a passkey at the provider. Left out if this server has not set that up; clients then do not offer it.
  @BuiltValueField(wireName: r'addPasskeyParameters')
  BuiltMap<String, String>? get addPasskeyParameters;

  /// The same to change the password, or to set the first one.
  @BuiltValueField(wireName: r'changePasswordParameters')
  BuiltMap<String, String>? get changePasswordParameters;

  /// The same to change the e-mail address.
  @BuiltValueField(wireName: r'changeEmailParameters')
  BuiltMap<String, String>? get changeEmailParameters;

  /// The same to add an authenticator app for one-time codes.
  @BuiltValueField(wireName: r'addTotpParameters')
  BuiltMap<String, String>? get addTotpParameters;

  /// The provider's own page to manage the account, for what the server offers no parameters for. Left out if the server names none.
  @BuiltValueField(wireName: r'accountUrl')
  String? get accountUrl;

  AuthConfigResponse._();

  factory AuthConfigResponse([void updates(AuthConfigResponseBuilder b)]) =
      _$AuthConfigResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AuthConfigResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AuthConfigResponse> get serializer =>
      _$AuthConfigResponseSerializer();
}

class _$AuthConfigResponseSerializer
    implements PrimitiveSerializer<AuthConfigResponse> {
  @override
  final Iterable<Type> types = const [AuthConfigResponse, _$AuthConfigResponse];

  @override
  final String wireName = r'AuthConfigResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AuthConfigResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'issuer';
    yield serializers.serialize(
      object.issuer,
      specifiedType: const FullType(String),
    );
    yield r'clientId';
    yield serializers.serialize(
      object.clientId,
      specifiedType: const FullType(String),
    );
    yield r'scopes';
    yield serializers.serialize(
      object.scopes,
      specifiedType: const FullType(BuiltList, [FullType(String)]),
    );
    yield r'resourceIndicator';
    yield serializers.serialize(
      object.resourceIndicator,
      specifiedType: const FullType(bool),
    );
    if (object.addPasskeyParameters != null) {
      yield r'addPasskeyParameters';
      yield serializers.serialize(
        object.addPasskeyParameters,
        specifiedType: const FullType.nullable(BuiltMap, [
          FullType(String),
          FullType(String),
        ]),
      );
    }
    if (object.changePasswordParameters != null) {
      yield r'changePasswordParameters';
      yield serializers.serialize(
        object.changePasswordParameters,
        specifiedType: const FullType.nullable(BuiltMap, [
          FullType(String),
          FullType(String),
        ]),
      );
    }
    if (object.changeEmailParameters != null) {
      yield r'changeEmailParameters';
      yield serializers.serialize(
        object.changeEmailParameters,
        specifiedType: const FullType.nullable(BuiltMap, [
          FullType(String),
          FullType(String),
        ]),
      );
    }
    if (object.addTotpParameters != null) {
      yield r'addTotpParameters';
      yield serializers.serialize(
        object.addTotpParameters,
        specifiedType: const FullType.nullable(BuiltMap, [
          FullType(String),
          FullType(String),
        ]),
      );
    }
    if (object.accountUrl != null) {
      yield r'accountUrl';
      yield serializers.serialize(
        object.accountUrl,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    AuthConfigResponse object, {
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
    required AuthConfigResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'issuer':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.issuer = valueDes;
          break;
        case r'clientId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.clientId = valueDes;
          break;
        case r'scopes':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(String)]),
          ) as BuiltList<String>;
          result.scopes.replace(valueDes);
          break;
        case r'resourceIndicator':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.resourceIndicator = valueDes;
          break;
        case r'addPasskeyParameters':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(BuiltMap, [
              FullType(String),
              FullType(String),
            ]),
          ) as BuiltMap<String, String>?;
          if (valueDes == null) continue;
          result.addPasskeyParameters.replace(valueDes);
          break;
        case r'changePasswordParameters':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(BuiltMap, [
              FullType(String),
              FullType(String),
            ]),
          ) as BuiltMap<String, String>?;
          if (valueDes == null) continue;
          result.changePasswordParameters.replace(valueDes);
          break;
        case r'changeEmailParameters':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(BuiltMap, [
              FullType(String),
              FullType(String),
            ]),
          ) as BuiltMap<String, String>?;
          if (valueDes == null) continue;
          result.changeEmailParameters.replace(valueDes);
          break;
        case r'addTotpParameters':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(BuiltMap, [
              FullType(String),
              FullType(String),
            ]),
          ) as BuiltMap<String, String>?;
          if (valueDes == null) continue;
          result.addTotpParameters.replace(valueDes);
          break;
        case r'accountUrl':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.accountUrl = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AuthConfigResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AuthConfigResponseBuilder();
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
