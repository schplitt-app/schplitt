//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/delete_receipt_mutation.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'mutation_request_one_of10.g.dart';

/// MutationRequestOneOf10
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [expenseId]
/// * [receiptId]
/// * [version] - The version the deletion is based on.
/// * [type]
@BuiltValue()
abstract class MutationRequestOneOf10
    implements
        DeleteReceiptMutation,
        Built<MutationRequestOneOf10, MutationRequestOneOf10Builder> {
  @BuiltValueField(wireName: r'type')
  MutationRequestOneOf10TypeEnum get type;
  // enum typeEnum {  deleteReceipt,  };

  MutationRequestOneOf10._();

  factory MutationRequestOneOf10([
    void updates(MutationRequestOneOf10Builder b),
  ]) = _$MutationRequestOneOf10;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MutationRequestOneOf10Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MutationRequestOneOf10> get serializer =>
      _$MutationRequestOneOf10Serializer();
}

class _$MutationRequestOneOf10Serializer
    implements PrimitiveSerializer<MutationRequestOneOf10> {
  @override
  final Iterable<Type> types = const [
    MutationRequestOneOf10,
    _$MutationRequestOneOf10,
  ];

  @override
  final String wireName = r'MutationRequestOneOf10';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MutationRequestOneOf10 object, {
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
      specifiedType: const FullType(MutationRequestOneOf10TypeEnum),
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
  }

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf10 object, {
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
    required MutationRequestOneOf10Builder result,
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
            specifiedType: const FullType(MutationRequestOneOf10TypeEnum),
          ) as MutationRequestOneOf10TypeEnum;
          result.type = valueDes;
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
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  MutationRequestOneOf10 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MutationRequestOneOf10Builder();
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

class MutationRequestOneOf10TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'deleteReceipt')
  static const MutationRequestOneOf10TypeEnum deleteReceipt =
      _$mutationRequestOneOf10TypeEnum_deleteReceipt;

  static Serializer<MutationRequestOneOf10TypeEnum> get serializer =>
      _$mutationRequestOneOf10TypeEnumSerializer;

  const MutationRequestOneOf10TypeEnum._(String name) : super(name);

  static BuiltSet<MutationRequestOneOf10TypeEnum> get values =>
      _$mutationRequestOneOf10TypeEnumValues;
  static MutationRequestOneOf10TypeEnum valueOf(String name) =>
      _$mutationRequestOneOf10TypeEnumValueOf(name);
}
