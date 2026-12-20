//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/totp_app_response.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'sign_in_methods_response.g.dart';

/// SignInMethodsResponse
///
/// Properties:
/// * [hasPassword] - Whether the account has a password. One that came from another provider, such as Google, has none until the user sets one.
/// * [totpApps] - Authenticator apps whose one-time codes the provider asks for after the password, oldest first.
@BuiltValue()
abstract class SignInMethodsResponse
    implements Built<SignInMethodsResponse, SignInMethodsResponseBuilder> {
  /// Whether the account has a password. One that came from another provider, such as Google, has none until the user sets one.
  @BuiltValueField(wireName: r'hasPassword')
  bool get hasPassword;

  /// Authenticator apps whose one-time codes the provider asks for after the password, oldest first.
  @BuiltValueField(wireName: r'totpApps')
  BuiltList<TotpAppResponse> get totpApps;

  SignInMethodsResponse._();

  factory SignInMethodsResponse([
    void updates(SignInMethodsResponseBuilder b),
  ]) = _$SignInMethodsResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SignInMethodsResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SignInMethodsResponse> get serializer =>
      _$SignInMethodsResponseSerializer();
}

class _$SignInMethodsResponseSerializer
    implements PrimitiveSerializer<SignInMethodsResponse> {
  @override
  final Iterable<Type> types = const [
    SignInMethodsResponse,
    _$SignInMethodsResponse,
  ];

  @override
  final String wireName = r'SignInMethodsResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SignInMethodsResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'hasPassword';
    yield serializers.serialize(
      object.hasPassword,
      specifiedType: const FullType(bool),
    );
    yield r'totpApps';
    yield serializers.serialize(
      object.totpApps,
      specifiedType: const FullType(BuiltList, [FullType(TotpAppResponse)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SignInMethodsResponse object, {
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
    required SignInMethodsResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'hasPassword':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.hasPassword = valueDes;
          break;
        case r'totpApps':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(TotpAppResponse),
            ]),
          ) as BuiltList<TotpAppResponse>;
          result.totpApps.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SignInMethodsResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SignInMethodsResponseBuilder();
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
