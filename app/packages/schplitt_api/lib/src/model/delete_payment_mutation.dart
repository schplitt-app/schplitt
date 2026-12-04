//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'delete_payment_mutation.g.dart';

/// DeletePaymentMutation
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [paymentId]
/// * [version] - The version the deletion is based on.
@BuiltValue(instantiable: false)
abstract class DeletePaymentMutation {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'groupId')
  String get groupId;

  @BuiltValueField(wireName: r'paymentId')
  String get paymentId;

  /// The version the deletion is based on.
  @BuiltValueField(wireName: r'version')
  int get version;

  @BuiltValueSerializer(custom: true)
  static Serializer<DeletePaymentMutation> get serializer =>
      _$DeletePaymentMutationSerializer();
}

class _$DeletePaymentMutationSerializer
    implements PrimitiveSerializer<DeletePaymentMutation> {
  @override
  final Iterable<Type> types = const [DeletePaymentMutation];

  @override
  final String wireName = r'DeletePaymentMutation';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    DeletePaymentMutation object, {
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
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    DeletePaymentMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  DeletePaymentMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($DeletePaymentMutation),
    ) as $DeletePaymentMutation;
  }
}

/// a concrete implementation of [DeletePaymentMutation], since [DeletePaymentMutation] is not instantiable
@BuiltValue(instantiable: true)
abstract class $DeletePaymentMutation
    implements
        DeletePaymentMutation,
        Built<$DeletePaymentMutation, $DeletePaymentMutationBuilder> {
  $DeletePaymentMutation._();

  factory $DeletePaymentMutation([
    void Function($DeletePaymentMutationBuilder)? updates,
  ]) = _$$DeletePaymentMutation;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($DeletePaymentMutationBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$DeletePaymentMutation> get serializer =>
      _$$DeletePaymentMutationSerializer();
}

class _$$DeletePaymentMutationSerializer
    implements PrimitiveSerializer<$DeletePaymentMutation> {
  @override
  final Iterable<Type> types = const [
    $DeletePaymentMutation,
    _$$DeletePaymentMutation,
  ];

  @override
  final String wireName = r'$DeletePaymentMutation';

  @override
  Object serialize(
    Serializers serializers,
    $DeletePaymentMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(DeletePaymentMutation),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required DeletePaymentMutationBuilder result,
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
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  $DeletePaymentMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $DeletePaymentMutationBuilder();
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
