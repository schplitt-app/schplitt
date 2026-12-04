//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'device_notifications_response.g.dart';

/// DeviceNotificationsResponse
///
/// Properties:
/// * [newExpenses]
/// * [changedExpenses]
/// * [payments]
/// * [newMembers]
/// * [paymentReminders]
@BuiltValue()
abstract class DeviceNotificationsResponse
    implements
        Built<DeviceNotificationsResponse, DeviceNotificationsResponseBuilder> {
  @BuiltValueField(wireName: r'newExpenses')
  bool get newExpenses;

  @BuiltValueField(wireName: r'changedExpenses')
  bool get changedExpenses;

  @BuiltValueField(wireName: r'payments')
  bool get payments;

  @BuiltValueField(wireName: r'newMembers')
  bool get newMembers;

  @BuiltValueField(wireName: r'paymentReminders')
  bool get paymentReminders;

  DeviceNotificationsResponse._();

  factory DeviceNotificationsResponse([
    void updates(DeviceNotificationsResponseBuilder b),
  ]) = _$DeviceNotificationsResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(DeviceNotificationsResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<DeviceNotificationsResponse> get serializer =>
      _$DeviceNotificationsResponseSerializer();
}

class _$DeviceNotificationsResponseSerializer
    implements PrimitiveSerializer<DeviceNotificationsResponse> {
  @override
  final Iterable<Type> types = const [
    DeviceNotificationsResponse,
    _$DeviceNotificationsResponse,
  ];

  @override
  final String wireName = r'DeviceNotificationsResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    DeviceNotificationsResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'newExpenses';
    yield serializers.serialize(
      object.newExpenses,
      specifiedType: const FullType(bool),
    );
    yield r'changedExpenses';
    yield serializers.serialize(
      object.changedExpenses,
      specifiedType: const FullType(bool),
    );
    yield r'payments';
    yield serializers.serialize(
      object.payments,
      specifiedType: const FullType(bool),
    );
    yield r'newMembers';
    yield serializers.serialize(
      object.newMembers,
      specifiedType: const FullType(bool),
    );
    yield r'paymentReminders';
    yield serializers.serialize(
      object.paymentReminders,
      specifiedType: const FullType(bool),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    DeviceNotificationsResponse object, {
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
    required DeviceNotificationsResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'newExpenses':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.newExpenses = valueDes;
          break;
        case r'changedExpenses':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.changedExpenses = valueDes;
          break;
        case r'payments':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.payments = valueDes;
          break;
        case r'newMembers':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.newMembers = valueDes;
          break;
        case r'paymentReminders':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.paymentReminders = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  DeviceNotificationsResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = DeviceNotificationsResponseBuilder();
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
