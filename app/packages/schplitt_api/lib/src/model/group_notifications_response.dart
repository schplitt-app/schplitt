//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'group_notifications_response.g.dart';

/// GroupNotificationsResponse
///
/// Properties:
/// * [muted] - No device of the user is notified about the group.
@BuiltValue()
abstract class GroupNotificationsResponse
    implements
        Built<GroupNotificationsResponse, GroupNotificationsResponseBuilder> {
  /// No device of the user is notified about the group.
  @BuiltValueField(wireName: r'muted')
  bool get muted;

  GroupNotificationsResponse._();

  factory GroupNotificationsResponse([
    void updates(GroupNotificationsResponseBuilder b),
  ]) = _$GroupNotificationsResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(GroupNotificationsResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<GroupNotificationsResponse> get serializer =>
      _$GroupNotificationsResponseSerializer();
}

class _$GroupNotificationsResponseSerializer
    implements PrimitiveSerializer<GroupNotificationsResponse> {
  @override
  final Iterable<Type> types = const [
    GroupNotificationsResponse,
    _$GroupNotificationsResponse,
  ];

  @override
  final String wireName = r'GroupNotificationsResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    GroupNotificationsResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'muted';
    yield serializers.serialize(
      object.muted,
      specifiedType: const FullType(bool),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    GroupNotificationsResponse object, {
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
    required GroupNotificationsResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'muted':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.muted = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  GroupNotificationsResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = GroupNotificationsResponseBuilder();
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
