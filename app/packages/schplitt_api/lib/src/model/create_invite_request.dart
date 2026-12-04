//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'create_invite_request.g.dart';

/// Fields left out get their defaults.
///
/// Properties:
/// * [expiresInHours] - 1 to 720 hours (30 days); 168 (one week) if left out.
/// * [maxUses] - 1 to 1000; any number if left out. Personal invites can be used once.
/// * [placeholderId] - Makes a personal invite: whoever accepts it becomes this placeholder, with its expenses and balance.
@BuiltValue()
abstract class CreateInviteRequest
    implements Built<CreateInviteRequest, CreateInviteRequestBuilder> {
  /// 1 to 720 hours (30 days); 168 (one week) if left out.
  @BuiltValueField(wireName: r'expiresInHours')
  int? get expiresInHours;

  /// 1 to 1000; any number if left out. Personal invites can be used once.
  @BuiltValueField(wireName: r'maxUses')
  int? get maxUses;

  /// Makes a personal invite: whoever accepts it becomes this placeholder, with its expenses and balance.
  @BuiltValueField(wireName: r'placeholderId')
  String? get placeholderId;

  CreateInviteRequest._();

  factory CreateInviteRequest([void updates(CreateInviteRequestBuilder b)]) =
      _$CreateInviteRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CreateInviteRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CreateInviteRequest> get serializer =>
      _$CreateInviteRequestSerializer();
}

class _$CreateInviteRequestSerializer
    implements PrimitiveSerializer<CreateInviteRequest> {
  @override
  final Iterable<Type> types = const [
    CreateInviteRequest,
    _$CreateInviteRequest,
  ];

  @override
  final String wireName = r'CreateInviteRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CreateInviteRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    if (object.expiresInHours != null) {
      yield r'expiresInHours';
      yield serializers.serialize(
        object.expiresInHours,
        specifiedType: const FullType.nullable(int),
      );
    }
    if (object.maxUses != null) {
      yield r'maxUses';
      yield serializers.serialize(
        object.maxUses,
        specifiedType: const FullType.nullable(int),
      );
    }
    if (object.placeholderId != null) {
      yield r'placeholderId';
      yield serializers.serialize(
        object.placeholderId,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    CreateInviteRequest object, {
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
    required CreateInviteRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'expiresInHours':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(int),
          ) as int?;
          if (valueDes == null) continue;
          result.expiresInHours = valueDes;
          break;
        case r'maxUses':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(int),
          ) as int?;
          if (valueDes == null) continue;
          result.maxUses = valueDes;
          break;
        case r'placeholderId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.placeholderId = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CreateInviteRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CreateInviteRequestBuilder();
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
