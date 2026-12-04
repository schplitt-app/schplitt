//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'delete_receipt_mutation.g.dart';

/// Receipts are uploaded online (`uploadReceipt`), but may be deleted offline.
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [expenseId]
/// * [receiptId]
/// * [version] - The version the deletion is based on.
@BuiltValue(instantiable: false)
abstract class DeleteReceiptMutation {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'groupId')
  String get groupId;

  @BuiltValueField(wireName: r'expenseId')
  String get expenseId;

  @BuiltValueField(wireName: r'receiptId')
  String get receiptId;

  /// The version the deletion is based on.
  @BuiltValueField(wireName: r'version')
  int get version;

  @BuiltValueSerializer(custom: true)
  static Serializer<DeleteReceiptMutation> get serializer =>
      _$DeleteReceiptMutationSerializer();
}

class _$DeleteReceiptMutationSerializer
    implements PrimitiveSerializer<DeleteReceiptMutation> {
  @override
  final Iterable<Type> types = const [DeleteReceiptMutation];

  @override
  final String wireName = r'DeleteReceiptMutation';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    DeleteReceiptMutation object, {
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
    yield r'expenseId';
    yield serializers.serialize(
      object.expenseId,
      specifiedType: const FullType(String),
    );
    yield r'receiptId';
    yield serializers.serialize(
      object.receiptId,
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
    DeleteReceiptMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  DeleteReceiptMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($DeleteReceiptMutation),
    ) as $DeleteReceiptMutation;
  }
}

/// a concrete implementation of [DeleteReceiptMutation], since [DeleteReceiptMutation] is not instantiable
@BuiltValue(instantiable: true)
abstract class $DeleteReceiptMutation
    implements
        DeleteReceiptMutation,
        Built<$DeleteReceiptMutation, $DeleteReceiptMutationBuilder> {
  $DeleteReceiptMutation._();

  factory $DeleteReceiptMutation([
    void Function($DeleteReceiptMutationBuilder)? updates,
  ]) = _$$DeleteReceiptMutation;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($DeleteReceiptMutationBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$DeleteReceiptMutation> get serializer =>
      _$$DeleteReceiptMutationSerializer();
}

class _$$DeleteReceiptMutationSerializer
    implements PrimitiveSerializer<$DeleteReceiptMutation> {
  @override
  final Iterable<Type> types = const [
    $DeleteReceiptMutation,
    _$$DeleteReceiptMutation,
  ];

  @override
  final String wireName = r'$DeleteReceiptMutation';

  @override
  Object serialize(
    Serializers serializers,
    $DeleteReceiptMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(DeleteReceiptMutation),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required DeleteReceiptMutationBuilder result,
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
        case r'expenseId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.expenseId = valueDes;
          break;
        case r'receiptId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.receiptId = valueDes;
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
  $DeleteReceiptMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $DeleteReceiptMutationBuilder();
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
