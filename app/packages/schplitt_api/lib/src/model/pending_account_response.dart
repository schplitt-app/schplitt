//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'pending_account_response.g.dart';

/// An account waiting for approval.
///
/// Properties:
/// * [id]
/// * [displayName] - The name from the identity provider.
/// * [email] - The verified address; `null` if the provider has none.
/// * [registeredAt] - When the user first signed in to Schplitt.
@BuiltValue()
abstract class PendingAccountResponse
    implements Built<PendingAccountResponse, PendingAccountResponseBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  /// The name from the identity provider.
  @BuiltValueField(wireName: r'displayName')
  String get displayName;

  /// The verified address; `null` if the provider has none.
  @BuiltValueField(wireName: r'email')
  String? get email;

  /// When the user first signed in to Schplitt.
  @BuiltValueField(wireName: r'registeredAt')
  DateTime get registeredAt;

  PendingAccountResponse._();

  factory PendingAccountResponse([
    void updates(PendingAccountResponseBuilder b),
  ]) = _$PendingAccountResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(PendingAccountResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<PendingAccountResponse> get serializer =>
      _$PendingAccountResponseSerializer();
}

class _$PendingAccountResponseSerializer
    implements PrimitiveSerializer<PendingAccountResponse> {
  @override
  final Iterable<Type> types = const [
    PendingAccountResponse,
    _$PendingAccountResponse,
  ];

  @override
  final String wireName = r'PendingAccountResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    PendingAccountResponse object, {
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
    yield r'registeredAt';
    yield serializers.serialize(
      object.registeredAt,
      specifiedType: const FullType(DateTime),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    PendingAccountResponse object, {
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
    required PendingAccountResponseBuilder result,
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
        case r'registeredAt':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.registeredAt = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  PendingAccountResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = PendingAccountResponseBuilder();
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
