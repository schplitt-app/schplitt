//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/affected_group_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'account_deletion_response.g.dart';

/// What deleting the account would do.
///
/// Properties:
/// * [deletedGroups] - Groups where nobody else has an account; they are deleted. In all other groups the user stays as a placeholder with their name.
/// * [blockingGroups] - Groups the user is the only owner of, with other members who have an account. While there are any, the account cannot be deleted: make another member an owner first.
/// * [providerAccount] - Whether the account at the identity provider is deleted too; otherwise the user deletes it there.
@BuiltValue()
abstract class AccountDeletionResponse
    implements Built<AccountDeletionResponse, AccountDeletionResponseBuilder> {
  /// Groups where nobody else has an account; they are deleted. In all other groups the user stays as a placeholder with their name.
  @BuiltValueField(wireName: r'deletedGroups')
  BuiltList<AffectedGroupResponse> get deletedGroups;

  /// Groups the user is the only owner of, with other members who have an account. While there are any, the account cannot be deleted: make another member an owner first.
  @BuiltValueField(wireName: r'blockingGroups')
  BuiltList<AffectedGroupResponse> get blockingGroups;

  /// Whether the account at the identity provider is deleted too; otherwise the user deletes it there.
  @BuiltValueField(wireName: r'providerAccount')
  bool get providerAccount;

  AccountDeletionResponse._();

  factory AccountDeletionResponse([
    void updates(AccountDeletionResponseBuilder b),
  ]) = _$AccountDeletionResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AccountDeletionResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AccountDeletionResponse> get serializer =>
      _$AccountDeletionResponseSerializer();
}

class _$AccountDeletionResponseSerializer
    implements PrimitiveSerializer<AccountDeletionResponse> {
  @override
  final Iterable<Type> types = const [
    AccountDeletionResponse,
    _$AccountDeletionResponse,
  ];

  @override
  final String wireName = r'AccountDeletionResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AccountDeletionResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'deletedGroups';
    yield serializers.serialize(
      object.deletedGroups,
      specifiedType: const FullType(BuiltList, [
        FullType(AffectedGroupResponse),
      ]),
    );
    yield r'blockingGroups';
    yield serializers.serialize(
      object.blockingGroups,
      specifiedType: const FullType(BuiltList, [
        FullType(AffectedGroupResponse),
      ]),
    );
    yield r'providerAccount';
    yield serializers.serialize(
      object.providerAccount,
      specifiedType: const FullType(bool),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AccountDeletionResponse object, {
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
    required AccountDeletionResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'deletedGroups':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(AffectedGroupResponse),
            ]),
          ) as BuiltList<AffectedGroupResponse>;
          result.deletedGroups.replace(valueDes);
          break;
        case r'blockingGroups':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(AffectedGroupResponse),
            ]),
          ) as BuiltList<AffectedGroupResponse>;
          result.blockingGroups.replace(valueDes);
          break;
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
  AccountDeletionResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AccountDeletionResponseBuilder();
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
