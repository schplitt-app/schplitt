//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'deleted_account_response.g.dart';

/// The account is deleted.
///
/// Properties:
/// * [providerAccount] - Whether the account at the identity provider is gone too.
@BuiltValue()
abstract class DeletedAccountResponse
    implements Built<DeletedAccountResponse, DeletedAccountResponseBuilder> {
  /// Whether the account at the identity provider is gone too.
  @BuiltValueField(wireName: r'providerAccount')
  bool get providerAccount;

  DeletedAccountResponse._();

  factory DeletedAccountResponse([
    void updates(DeletedAccountResponseBuilder b),
  ]) = _$DeletedAccountResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(DeletedAccountResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<DeletedAccountResponse> get serializer =>
      _$DeletedAccountResponseSerializer();
}

class _$DeletedAccountResponseSerializer
    implements PrimitiveSerializer<DeletedAccountResponse> {
  @override
  final Iterable<Type> types = const [
    DeletedAccountResponse,
    _$DeletedAccountResponse,
  ];

  @override
  final String wireName = r'DeletedAccountResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    DeletedAccountResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'providerAccount';
    yield serializers.serialize(
      object.providerAccount,
      specifiedType: const FullType(bool),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    DeletedAccountResponse object, {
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
    required DeletedAccountResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'providerAccount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.providerAccount = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  DeletedAccountResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = DeletedAccountResponseBuilder();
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
