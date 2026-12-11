//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/payment_details_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'me_response.g.dart';

/// The signed-in user. The e-mail comes from the identity provider; the name, taken from it when the account was created, is the user's own.
///
/// Properties:
/// * [id]
/// * [displayName]
/// * [email] - Only a verified address; `null` if there is none.
/// * [locale] - BCP 47 language tag such as `de` or `en-GB`.
/// * [defaultCurrency]
/// * [approved] - `false` while the account waits for an admin's approval (ADR 0004): until then, every other request answers 403 `account_pending`, except signing out and deleting the account.
/// * [admin] - Whether the user is an admin of this server, who approves new accounts.
/// * [paymentDetails] - Where the user wants to be paid back (ADR 0011). Servers before 0.1.0-rc.10 do not send it.
@BuiltValue()
abstract class MeResponse implements Built<MeResponse, MeResponseBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'displayName')
  String get displayName;

  /// Only a verified address; `null` if there is none.
  @BuiltValueField(wireName: r'email')
  String? get email;

  /// BCP 47 language tag such as `de` or `en-GB`.
  @BuiltValueField(wireName: r'locale')
  String get locale;

  @BuiltValueField(wireName: r'defaultCurrency')
  String get defaultCurrency;

  /// `false` while the account waits for an admin's approval (ADR 0004): until then, every other request answers 403 `account_pending`, except signing out and deleting the account.
  @BuiltValueField(wireName: r'approved')
  bool get approved;

  /// Whether the user is an admin of this server, who approves new accounts.
  @BuiltValueField(wireName: r'admin')
  bool get admin;

  /// Where the user wants to be paid back (ADR 0011). Servers before 0.1.0-rc.10 do not send it.
  @BuiltValueField(wireName: r'paymentDetails')
  PaymentDetailsResponse? get paymentDetails;

  MeResponse._();

  factory MeResponse([void updates(MeResponseBuilder b)]) = _$MeResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MeResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MeResponse> get serializer => _$MeResponseSerializer();
}

class _$MeResponseSerializer implements PrimitiveSerializer<MeResponse> {
  @override
  final Iterable<Type> types = const [MeResponse, _$MeResponse];

  @override
  final String wireName = r'MeResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MeResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'displayName';
    yield serializers.serialize(
      object.displayName,
      specifiedType: const FullType(String),
    );
    yield r'email';
    yield object.email == null
        ? null
        : serializers.serialize(
            object.email,
            specifiedType: const FullType.nullable(String),
          );
    yield r'locale';
    yield serializers.serialize(
      object.locale,
      specifiedType: const FullType(String),
    );
    yield r'defaultCurrency';
    yield serializers.serialize(
      object.defaultCurrency,
      specifiedType: const FullType(String),
    );
    yield r'approved';
    yield serializers.serialize(
      object.approved,
      specifiedType: const FullType(bool),
    );
    yield r'admin';
    yield serializers.serialize(
      object.admin,
      specifiedType: const FullType(bool),
    );
    if (object.paymentDetails != null) {
      yield r'paymentDetails';
      yield serializers.serialize(
        object.paymentDetails,
        specifiedType: const FullType.nullable(PaymentDetailsResponse),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    MeResponse object, {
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
    required MeResponseBuilder result,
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
        case r'displayName':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.displayName = valueDes;
          break;
        case r'email':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.email = valueDes;
          break;
        case r'locale':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.locale = valueDes;
          break;
        case r'defaultCurrency':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.defaultCurrency = valueDes;
          break;
        case r'approved':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.approved = valueDes;
          break;
        case r'admin':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.admin = valueDes;
          break;
        case r'paymentDetails':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(PaymentDetailsResponse),
          ) as PaymentDetailsResponse?;
          if (valueDes == null) continue;
          result.paymentDetails.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  MeResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MeResponseBuilder();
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
