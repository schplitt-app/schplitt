//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/create_payment_request.dart';
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/create_payment_mutation.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'mutation_request_one_of3.g.dart';

/// MutationRequestOneOf3
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [paymentId]
/// * [payment]
/// * [type]
@BuiltValue()
abstract class MutationRequestOneOf3
    implements
        CreatePaymentMutation,
        Built<MutationRequestOneOf3, MutationRequestOneOf3Builder> {
  @BuiltValueField(wireName: r'type')
  MutationRequestOneOf3TypeEnum get type;
  // enum typeEnum {  createPayment,  };

  MutationRequestOneOf3._();

  factory MutationRequestOneOf3([
    void updates(MutationRequestOneOf3Builder b),
  ]) = _$MutationRequestOneOf3;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MutationRequestOneOf3Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MutationRequestOneOf3> get serializer =>
      _$MutationRequestOneOf3Serializer();
}

class _$MutationRequestOneOf3Serializer
    implements PrimitiveSerializer<MutationRequestOneOf3> {
  @override
  final Iterable<Type> types = const [
    MutationRequestOneOf3,
    _$MutationRequestOneOf3,
  ];

  @override
  final String wireName = r'MutationRequestOneOf3';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MutationRequestOneOf3 object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'payment';
    yield serializers.serialize(
      object.payment,
      specifiedType: const FullType(CreatePaymentRequest),
    );
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'type';
    yield serializers.serialize(
      object.type,
      specifiedType: const FullType(MutationRequestOneOf3TypeEnum),
    );
    yield r'paymentId';
    yield serializers.serialize(
      object.paymentId,
      specifiedType: const FullType(String),
    );
    yield r'groupId';
    yield serializers.serialize(
      object.groupId,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf3 object, {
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
    required MutationRequestOneOf3Builder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'payment':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(CreatePaymentRequest),
          ) as CreatePaymentRequest;
          result.payment.replace(valueDes);
          break;
        case r'id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.id = valueDes;
          break;
        case r'type':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(MutationRequestOneOf3TypeEnum),
          ) as MutationRequestOneOf3TypeEnum;
          result.type = valueDes;
          break;
        case r'paymentId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.paymentId = valueDes;
          break;
        case r'groupId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.groupId = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  MutationRequestOneOf3 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MutationRequestOneOf3Builder();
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

class MutationRequestOneOf3TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'createPayment')
  static const MutationRequestOneOf3TypeEnum createPayment =
      _$mutationRequestOneOf3TypeEnum_createPayment;

  static Serializer<MutationRequestOneOf3TypeEnum> get serializer =>
      _$mutationRequestOneOf3TypeEnumSerializer;

  const MutationRequestOneOf3TypeEnum._(String name) : super(name);

  static BuiltSet<MutationRequestOneOf3TypeEnum> get values =>
      _$mutationRequestOneOf3TypeEnumValues;
  static MutationRequestOneOf3TypeEnum valueOf(String name) =>
      _$mutationRequestOneOf3TypeEnumValueOf(name);
}
