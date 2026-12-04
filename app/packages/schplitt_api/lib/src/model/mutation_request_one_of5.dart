//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/delete_payment_mutation.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'mutation_request_one_of5.g.dart';

/// MutationRequestOneOf5
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [paymentId]
/// * [version] - The version the deletion is based on.
/// * [type]
@BuiltValue()
abstract class MutationRequestOneOf5
    implements
        DeletePaymentMutation,
        Built<MutationRequestOneOf5, MutationRequestOneOf5Builder> {
  @BuiltValueField(wireName: r'type')
  MutationRequestOneOf5TypeEnum get type;
  // enum typeEnum {  deletePayment,  };

  MutationRequestOneOf5._();

  factory MutationRequestOneOf5([
    void updates(MutationRequestOneOf5Builder b),
  ]) = _$MutationRequestOneOf5;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MutationRequestOneOf5Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MutationRequestOneOf5> get serializer =>
      _$MutationRequestOneOf5Serializer();
}

class _$MutationRequestOneOf5Serializer
    implements PrimitiveSerializer<MutationRequestOneOf5> {
  @override
  final Iterable<Type> types = const [
    MutationRequestOneOf5,
    _$MutationRequestOneOf5,
  ];

  @override
  final String wireName = r'MutationRequestOneOf5';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MutationRequestOneOf5 object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'type';
    yield serializers.serialize(
      object.type,
      specifiedType: const FullType(MutationRequestOneOf5TypeEnum),
    );
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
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
    MutationRequestOneOf5 object, {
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
    required MutationRequestOneOf5Builder result,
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
        case r'type':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(MutationRequestOneOf5TypeEnum),
          ) as MutationRequestOneOf5TypeEnum;
          result.type = valueDes;
          break;
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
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
  MutationRequestOneOf5 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MutationRequestOneOf5Builder();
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

class MutationRequestOneOf5TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'deletePayment')
  static const MutationRequestOneOf5TypeEnum deletePayment =
      _$mutationRequestOneOf5TypeEnum_deletePayment;

  static Serializer<MutationRequestOneOf5TypeEnum> get serializer =>
      _$mutationRequestOneOf5TypeEnumSerializer;

  const MutationRequestOneOf5TypeEnum._(String name) : super(name);

  static BuiltSet<MutationRequestOneOf5TypeEnum> get values =>
      _$mutationRequestOneOf5TypeEnumValues;
  static MutationRequestOneOf5TypeEnum valueOf(String name) =>
      _$mutationRequestOneOf5TypeEnumValueOf(name);
}
