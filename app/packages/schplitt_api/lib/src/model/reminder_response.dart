//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'reminder_response.g.dart';

/// A reminder the user sent.
///
/// Properties:
/// * [memberId] - The member reminded.
/// * [sentAt]
@BuiltValue()
abstract class ReminderResponse
    implements Built<ReminderResponse, ReminderResponseBuilder> {
  /// The member reminded.
  @BuiltValueField(wireName: r'memberId')
  String get memberId;

  @BuiltValueField(wireName: r'sentAt')
  DateTime get sentAt;

  ReminderResponse._();

  factory ReminderResponse([void updates(ReminderResponseBuilder b)]) =
      _$ReminderResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ReminderResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ReminderResponse> get serializer =>
      _$ReminderResponseSerializer();
}

class _$ReminderResponseSerializer
    implements PrimitiveSerializer<ReminderResponse> {
  @override
  final Iterable<Type> types = const [ReminderResponse, _$ReminderResponse];

  @override
  final String wireName = r'ReminderResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ReminderResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'memberId';
    yield serializers.serialize(
      object.memberId,
      specifiedType: const FullType(String),
    );
    yield r'sentAt';
    yield serializers.serialize(
      object.sentAt,
      specifiedType: const FullType(DateTime),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    ReminderResponse object, {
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
    required ReminderResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'memberId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.memberId = valueDes;
          break;
        case r'sentAt':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.sentAt = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ReminderResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ReminderResponseBuilder();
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
