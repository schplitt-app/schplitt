//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'update_group_notifications_request.g.dart';

/// UpdateGroupNotificationsRequest
///
/// Properties:
/// * [muted]
@BuiltValue()
abstract class UpdateGroupNotificationsRequest
    implements
        Built<
          UpdateGroupNotificationsRequest,
          UpdateGroupNotificationsRequestBuilder
        > {
  @BuiltValueField(wireName: r'muted')
  bool get muted;

  UpdateGroupNotificationsRequest._();

  factory UpdateGroupNotificationsRequest([
    void updates(UpdateGroupNotificationsRequestBuilder b),
  ]) = _$UpdateGroupNotificationsRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(UpdateGroupNotificationsRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<UpdateGroupNotificationsRequest> get serializer =>
      _$UpdateGroupNotificationsRequestSerializer();
}

class _$UpdateGroupNotificationsRequestSerializer
    implements PrimitiveSerializer<UpdateGroupNotificationsRequest> {
  @override
  final Iterable<Type> types = const [
    UpdateGroupNotificationsRequest,
    _$UpdateGroupNotificationsRequest,
  ];

  @override
  final String wireName = r'UpdateGroupNotificationsRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    UpdateGroupNotificationsRequest object, {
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
    UpdateGroupNotificationsRequest object, {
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
    required UpdateGroupNotificationsRequestBuilder result,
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
  UpdateGroupNotificationsRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = UpdateGroupNotificationsRequestBuilder();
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
