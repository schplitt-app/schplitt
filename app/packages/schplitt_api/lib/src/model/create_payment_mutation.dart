//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/create_payment_request.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'create_payment_mutation.g.dart';

/// CreatePaymentMutation
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [paymentId]
/// * [payment]
@BuiltValue(instantiable: false)
abstract class CreatePaymentMutation {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'groupId')
  String get groupId;

  @BuiltValueField(wireName: r'paymentId')
  String get paymentId;

  @BuiltValueField(wireName: r'payment')
  CreatePaymentRequest get payment;

  @BuiltValueSerializer(custom: true)
  static Serializer<CreatePaymentMutation> get serializer =>
      _$CreatePaymentMutationSerializer();
}

class _$CreatePaymentMutationSerializer
    implements PrimitiveSerializer<CreatePaymentMutation> {
  @override
  final Iterable<Type> types = const [CreatePaymentMutation];

  @override
  final String wireName = r'CreatePaymentMutation';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CreatePaymentMutation object, {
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
      specifiedType: const FullType(CreatePaymentRequest),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    CreatePaymentMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  CreatePaymentMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($CreatePaymentMutation),
    ) as $CreatePaymentMutation;
  }
}

/// a concrete implementation of [CreatePaymentMutation], since [CreatePaymentMutation] is not instantiable
@BuiltValue(instantiable: true)
abstract class $CreatePaymentMutation
    implements
        CreatePaymentMutation,
        Built<$CreatePaymentMutation, $CreatePaymentMutationBuilder> {
  $CreatePaymentMutation._();

  factory $CreatePaymentMutation([
    void Function($CreatePaymentMutationBuilder)? updates,
  ]) = _$$CreatePaymentMutation;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($CreatePaymentMutationBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$CreatePaymentMutation> get serializer =>
      _$$CreatePaymentMutationSerializer();
}

class _$$CreatePaymentMutationSerializer
    implements PrimitiveSerializer<$CreatePaymentMutation> {
  @override
  final Iterable<Type> types = const [
    $CreatePaymentMutation,
    _$$CreatePaymentMutation,
  ];

  @override
  final String wireName = r'$CreatePaymentMutation';

  @override
  Object serialize(
    Serializers serializers,
    $CreatePaymentMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(CreatePaymentMutation),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required CreatePaymentMutationBuilder result,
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
            specifiedType: const FullType(CreatePaymentRequest),
          ) as CreatePaymentRequest;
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
  $CreatePaymentMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $CreatePaymentMutationBuilder();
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
