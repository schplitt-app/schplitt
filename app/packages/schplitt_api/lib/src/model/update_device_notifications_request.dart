//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'update_device_notifications_request.g.dart';

/// The kinds of events the device is notified about. It is only notified about expenses and payments its user takes part in, never about what the user did themselves, and not from groups they muted.
///
/// Properties:
/// * [newExpenses] - Someone recorded an expense.
/// * [changedExpenses] - Someone changed or deleted an expense.
/// * [payments] - Someone recorded, changed or deleted a payment.
/// * [newMembers] - Someone joined one of the user's groups through an invite.
/// * [paymentReminders] - Someone asks the user to pay what they owe.
@BuiltValue()
abstract class UpdateDeviceNotificationsRequest
    implements
        Built<
          UpdateDeviceNotificationsRequest,
          UpdateDeviceNotificationsRequestBuilder
        > {
  /// Someone recorded an expense.
  @BuiltValueField(wireName: r'newExpenses')
  bool get newExpenses;

  /// Someone changed or deleted an expense.
  @BuiltValueField(wireName: r'changedExpenses')
  bool get changedExpenses;

  /// Someone recorded, changed or deleted a payment.
  @BuiltValueField(wireName: r'payments')
  bool get payments;

  /// Someone joined one of the user's groups through an invite.
  @BuiltValueField(wireName: r'newMembers')
  bool get newMembers;

  /// Someone asks the user to pay what they owe.
  @BuiltValueField(wireName: r'paymentReminders')
  bool get paymentReminders;

  UpdateDeviceNotificationsRequest._();

  factory UpdateDeviceNotificationsRequest([
    void updates(UpdateDeviceNotificationsRequestBuilder b),
  ]) = _$UpdateDeviceNotificationsRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(UpdateDeviceNotificationsRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<UpdateDeviceNotificationsRequest> get serializer =>
      _$UpdateDeviceNotificationsRequestSerializer();
}

class _$UpdateDeviceNotificationsRequestSerializer
    implements PrimitiveSerializer<UpdateDeviceNotificationsRequest> {
  @override
  final Iterable<Type> types = const [
    UpdateDeviceNotificationsRequest,
    _$UpdateDeviceNotificationsRequest,
  ];

  @override
  final String wireName = r'UpdateDeviceNotificationsRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    UpdateDeviceNotificationsRequest object, {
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
    UpdateDeviceNotificationsRequest object, {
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
    required UpdateDeviceNotificationsRequestBuilder result,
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
  UpdateDeviceNotificationsRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = UpdateDeviceNotificationsRequestBuilder();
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
