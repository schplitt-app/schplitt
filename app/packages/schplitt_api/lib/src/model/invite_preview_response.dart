//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'invite_preview_response.g.dart';

/// What an invite leads to; no member list and no amounts.
///
/// Properties:
/// * [groupName]
/// * [memberCount] - Including placeholders.
/// * [invitedBy] - The name of the member who created the invite.
/// * [placeholderName] - For a personal invite, the placeholder the user will become.
/// * [expiresAt]
@BuiltValue()
abstract class InvitePreviewResponse
    implements Built<InvitePreviewResponse, InvitePreviewResponseBuilder> {
  @BuiltValueField(wireName: r'groupName')
  String get groupName;

  /// Including placeholders.
  @BuiltValueField(wireName: r'memberCount')
  int get memberCount;

  /// The name of the member who created the invite.
  @BuiltValueField(wireName: r'invitedBy')
  String get invitedBy;

  /// For a personal invite, the placeholder the user will become.
  @BuiltValueField(wireName: r'placeholderName')
  String? get placeholderName;

  @BuiltValueField(wireName: r'expiresAt')
  DateTime get expiresAt;

  InvitePreviewResponse._();

  factory InvitePreviewResponse([
    void updates(InvitePreviewResponseBuilder b),
  ]) = _$InvitePreviewResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(InvitePreviewResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<InvitePreviewResponse> get serializer =>
      _$InvitePreviewResponseSerializer();
}

class _$InvitePreviewResponseSerializer
    implements PrimitiveSerializer<InvitePreviewResponse> {
  @override
  final Iterable<Type> types = const [
    InvitePreviewResponse,
    _$InvitePreviewResponse,
  ];

  @override
  final String wireName = r'InvitePreviewResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    InvitePreviewResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'groupName';
    yield serializers.serialize(
      object.groupName,
      specifiedType: const FullType(String),
    );
    yield r'memberCount';
    yield serializers.serialize(
      object.memberCount,
      specifiedType: const FullType(int),
    );
    yield r'invitedBy';
    yield serializers.serialize(
      object.invitedBy,
      specifiedType: const FullType(String),
    );
    yield r'placeholderName';
    yield object.placeholderName == null
        ? null
        : serializers.serialize(
            object.placeholderName,
            specifiedType: const FullType.nullable(String),
          );
    yield r'expiresAt';
    yield serializers.serialize(
      object.expiresAt,
      specifiedType: const FullType(DateTime),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    InvitePreviewResponse object, {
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
    required InvitePreviewResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'groupName':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.groupName = valueDes;
          break;
        case r'memberCount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.memberCount = valueDes;
          break;
        case r'invitedBy':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.invitedBy = valueDes;
          break;
        case r'placeholderName':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.placeholderName = valueDes;
          break;
        case r'expiresAt':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.expiresAt = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  InvitePreviewResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = InvitePreviewResponseBuilder();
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
