//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'linked_account_response.g.dart';

/// LinkedAccountResponse
///
/// Properties:
/// * [provider] - The login provider's name in requests.
/// * [name] - Its name for people.
/// * [linked] - Whether an account there is linked.
/// * [account] - What the linked account is called, often an e-mail address.
/// * [canUnlink] - Whether it can be unlinked: not if it is the only way to sign in.
/// * [linkParameters] - Parameters to add to an authorization request in which the identity provider links an account. The web app opens `/api/v1/auth/link-account?provider=<provider>` instead.
/// * [unlinkParameters] - Parameters to add to an authorization request whose access token may unlink the account: they make the identity provider ask the user to sign in again, unless they just did.
@BuiltValue()
abstract class LinkedAccountResponse
    implements Built<LinkedAccountResponse, LinkedAccountResponseBuilder> {
  /// The login provider's name in requests.
  @BuiltValueField(wireName: r'provider')
  String get provider;

  /// Its name for people.
  @BuiltValueField(wireName: r'name')
  String get name;

  /// Whether an account there is linked.
  @BuiltValueField(wireName: r'linked')
  bool get linked;

  /// What the linked account is called, often an e-mail address.
  @BuiltValueField(wireName: r'account')
  String? get account;

  /// Whether it can be unlinked: not if it is the only way to sign in.
  @BuiltValueField(wireName: r'canUnlink')
  bool get canUnlink;

  /// Parameters to add to an authorization request in which the identity provider links an account. The web app opens `/api/v1/auth/link-account?provider=<provider>` instead.
  @BuiltValueField(wireName: r'linkParameters')
  BuiltMap<String, String> get linkParameters;

  /// Parameters to add to an authorization request whose access token may unlink the account: they make the identity provider ask the user to sign in again, unless they just did.
  @BuiltValueField(wireName: r'unlinkParameters')
  BuiltMap<String, String> get unlinkParameters;

  LinkedAccountResponse._();

  factory LinkedAccountResponse([
    void updates(LinkedAccountResponseBuilder b),
  ]) = _$LinkedAccountResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(LinkedAccountResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<LinkedAccountResponse> get serializer =>
      _$LinkedAccountResponseSerializer();
}

class _$LinkedAccountResponseSerializer
    implements PrimitiveSerializer<LinkedAccountResponse> {
  @override
  final Iterable<Type> types = const [
    LinkedAccountResponse,
    _$LinkedAccountResponse,
  ];

  @override
  final String wireName = r'LinkedAccountResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    LinkedAccountResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'provider';
    yield serializers.serialize(
      object.provider,
      specifiedType: const FullType(String),
    );
    yield r'name';
    yield serializers.serialize(
      object.name,
      specifiedType: const FullType(String),
    );
    yield r'linked';
    yield serializers.serialize(
      object.linked,
      specifiedType: const FullType(bool),
    );
    yield r'account';
    yield object.account == null
        ? null
        : serializers.serialize(
            object.account,
            specifiedType: const FullType.nullable(String),
          );
    yield r'canUnlink';
    yield serializers.serialize(
      object.canUnlink,
      specifiedType: const FullType(bool),
    );
    yield r'linkParameters';
    yield serializers.serialize(
      object.linkParameters,
      specifiedType: const FullType(BuiltMap, [
        FullType(String),
        FullType(String),
      ]),
    );
    yield r'unlinkParameters';
    yield serializers.serialize(
      object.unlinkParameters,
      specifiedType: const FullType(BuiltMap, [
        FullType(String),
        FullType(String),
      ]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    LinkedAccountResponse object, {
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
    required LinkedAccountResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'provider':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.provider = valueDes;
          break;
        case r'name':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.name = valueDes;
          break;
        case r'linked':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.linked = valueDes;
          break;
        case r'account':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.account = valueDes;
          break;
        case r'canUnlink':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.canUnlink = valueDes;
          break;
        case r'linkParameters':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltMap, [
              FullType(String),
              FullType(String),
            ]),
          ) as BuiltMap<String, String>;
          result.linkParameters.replace(valueDes);
          break;
        case r'unlinkParameters':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltMap, [
              FullType(String),
              FullType(String),
            ]),
          ) as BuiltMap<String, String>;
          result.unlinkParameters.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  LinkedAccountResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = LinkedAccountResponseBuilder();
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
