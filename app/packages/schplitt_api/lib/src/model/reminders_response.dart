//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/reminder_response.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'reminders_response.g.dart';

/// RemindersResponse
///
/// Properties:
/// * [reminders] - Ordered by member.
@BuiltValue()
abstract class RemindersResponse
    implements Built<RemindersResponse, RemindersResponseBuilder> {
  /// Ordered by member.
  @BuiltValueField(wireName: r'reminders')
  BuiltList<ReminderResponse> get reminders;

  RemindersResponse._();

  factory RemindersResponse([void updates(RemindersResponseBuilder b)]) =
      _$RemindersResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(RemindersResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<RemindersResponse> get serializer =>
      _$RemindersResponseSerializer();
}

class _$RemindersResponseSerializer
    implements PrimitiveSerializer<RemindersResponse> {
  @override
  final Iterable<Type> types = const [RemindersResponse, _$RemindersResponse];

  @override
  final String wireName = r'RemindersResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    RemindersResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'reminders';
    yield serializers.serialize(
      object.reminders,
      specifiedType: const FullType(BuiltList, [FullType(ReminderResponse)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    RemindersResponse object, {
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
    required RemindersResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'reminders':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(ReminderResponse),
            ]),
          ) as BuiltList<ReminderResponse>;
          result.reminders.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  RemindersResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = RemindersResponseBuilder();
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
