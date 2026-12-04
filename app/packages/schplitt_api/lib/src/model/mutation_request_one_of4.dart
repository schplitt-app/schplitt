//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/update_payment_mutation.dart';
import 'package:schplitt_api/src/model/update_payment_request.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'mutation_request_one_of4.g.dart';

/// MutationRequestOneOf4
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [paymentId]
/// * [payment]
/// * [type]
@BuiltValue()
abstract class MutationRequestOneOf4
    implements
        UpdatePaymentMutation,
        Built<MutationRequestOneOf4, MutationRequestOneOf4Builder> {
  @BuiltValueField(wireName: r'type')
  MutationRequestOneOf4TypeEnum get type;
  // enum typeEnum {  updatePayment,  };

  MutationRequestOneOf4._();

  factory MutationRequestOneOf4([
    void updates(MutationRequestOneOf4Builder b),
  ]) = _$MutationRequestOneOf4;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MutationRequestOneOf4Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MutationRequestOneOf4> get serializer =>
      _$MutationRequestOneOf4Serializer();
}

class _$MutationRequestOneOf4Serializer
    implements PrimitiveSerializer<MutationRequestOneOf4> {
  @override
  final Iterable<Type> types = const [
    MutationRequestOneOf4,
    _$MutationRequestOneOf4,
  ];

  @override
  final String wireName = r'MutationRequestOneOf4';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MutationRequestOneOf4 object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'payment';
    yield serializers.serialize(
      object.payment,
      specifiedType: const FullType(UpdatePaymentRequest),
    );
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'type';
    yield serializers.serialize(
      object.type,
      specifiedType: const FullType(MutationRequestOneOf4TypeEnum),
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
    MutationRequestOneOf4 object, {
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
    required MutationRequestOneOf4Builder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'payment':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(UpdatePaymentRequest),
          ) as UpdatePaymentRequest;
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
            specifiedType: const FullType(MutationRequestOneOf4TypeEnum),
          ) as MutationRequestOneOf4TypeEnum;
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
  MutationRequestOneOf4 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MutationRequestOneOf4Builder();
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

class MutationRequestOneOf4TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'updatePayment')
  static const MutationRequestOneOf4TypeEnum updatePayment =
      _$mutationRequestOneOf4TypeEnum_updatePayment;

  static Serializer<MutationRequestOneOf4TypeEnum> get serializer =>
      _$mutationRequestOneOf4TypeEnumSerializer;

  const MutationRequestOneOf4TypeEnum._(String name) : super(name);

  static BuiltSet<MutationRequestOneOf4TypeEnum> get values =>
      _$mutationRequestOneOf4TypeEnumValues;
  static MutationRequestOneOf4TypeEnum valueOf(String name) =>
      _$mutationRequestOneOf4TypeEnumValueOf(name);
}
