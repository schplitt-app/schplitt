//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/update_payment_request.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'update_payment_mutation.g.dart';

/// UpdatePaymentMutation
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [paymentId]
/// * [payment]
@BuiltValue(instantiable: false)
abstract class UpdatePaymentMutation {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'groupId')
  String get groupId;

  @BuiltValueField(wireName: r'paymentId')
  String get paymentId;

  @BuiltValueField(wireName: r'payment')
  UpdatePaymentRequest get payment;

  @BuiltValueSerializer(custom: true)
  static Serializer<UpdatePaymentMutation> get serializer =>
      _$UpdatePaymentMutationSerializer();
}

class _$UpdatePaymentMutationSerializer
    implements PrimitiveSerializer<UpdatePaymentMutation> {
  @override
  final Iterable<Type> types = const [UpdatePaymentMutation];

  @override
  final String wireName = r'UpdatePaymentMutation';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    UpdatePaymentMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'groupId';
    yield serializers.serialize(
      object.groupId,
      specifiedType: const FullType(String),
    );
    yield r'paymentId';
    yield serializers.serialize(
      object.paymentId,
      specifiedType: const FullType(String),
    );
    yield r'payment';
    yield serializers.serialize(
      object.payment,
      specifiedType: const FullType(UpdatePaymentRequest),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    UpdatePaymentMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  UpdatePaymentMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($UpdatePaymentMutation),
    ) as $UpdatePaymentMutation;
  }
}

/// a concrete implementation of [UpdatePaymentMutation], since [UpdatePaymentMutation] is not instantiable
@BuiltValue(instantiable: true)
abstract class $UpdatePaymentMutation
    implements
        UpdatePaymentMutation,
        Built<$UpdatePaymentMutation, $UpdatePaymentMutationBuilder> {
  $UpdatePaymentMutation._();

  factory $UpdatePaymentMutation([
    void Function($UpdatePaymentMutationBuilder)? updates,
  ]) = _$$UpdatePaymentMutation;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($UpdatePaymentMutationBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$UpdatePaymentMutation> get serializer =>
      _$$UpdatePaymentMutationSerializer();
}

class _$$UpdatePaymentMutationSerializer
    implements PrimitiveSerializer<$UpdatePaymentMutation> {
  @override
  final Iterable<Type> types = const [
    $UpdatePaymentMutation,
    _$$UpdatePaymentMutation,
  ];

  @override
  final String wireName = r'$UpdatePaymentMutation';

  @override
  Object serialize(
    Serializers serializers,
    $UpdatePaymentMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(UpdatePaymentMutation),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required UpdatePaymentMutationBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.id = valueDes;
          break;
        case r'groupId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.groupId = valueDes;
          break;
        case r'paymentId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.paymentId = valueDes;
          break;
        case r'payment':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(UpdatePaymentRequest),
          ) as UpdatePaymentRequest;
          result.payment.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  $UpdatePaymentMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $UpdatePaymentMutationBuilder();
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
