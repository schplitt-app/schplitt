//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'delete_expense_mutation.g.dart';

/// DeleteExpenseMutation
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [expenseId]
/// * [version] - The version the deletion is based on.
@BuiltValue(instantiable: false)
abstract class DeleteExpenseMutation {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'groupId')
  String get groupId;

  @BuiltValueField(wireName: r'expenseId')
  String get expenseId;

  /// The version the deletion is based on.
  @BuiltValueField(wireName: r'version')
  int get version;

  @BuiltValueSerializer(custom: true)
  static Serializer<DeleteExpenseMutation> get serializer =>
      _$DeleteExpenseMutationSerializer();
}

class _$DeleteExpenseMutationSerializer
    implements PrimitiveSerializer<DeleteExpenseMutation> {
  @override
  final Iterable<Type> types = const [DeleteExpenseMutation];

  @override
  final String wireName = r'DeleteExpenseMutation';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    DeleteExpenseMutation object, {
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
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    DeleteExpenseMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  DeleteExpenseMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($DeleteExpenseMutation),
    ) as $DeleteExpenseMutation;
  }
}

/// a concrete implementation of [DeleteExpenseMutation], since [DeleteExpenseMutation] is not instantiable
@BuiltValue(instantiable: true)
abstract class $DeleteExpenseMutation
    implements
        DeleteExpenseMutation,
        Built<$DeleteExpenseMutation, $DeleteExpenseMutationBuilder> {
  $DeleteExpenseMutation._();

  factory $DeleteExpenseMutation([
    void Function($DeleteExpenseMutationBuilder)? updates,
  ]) = _$$DeleteExpenseMutation;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($DeleteExpenseMutationBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$DeleteExpenseMutation> get serializer =>
      _$$DeleteExpenseMutationSerializer();
}

class _$$DeleteExpenseMutationSerializer
    implements PrimitiveSerializer<$DeleteExpenseMutation> {
  @override
  final Iterable<Type> types = const [
    $DeleteExpenseMutation,
    _$$DeleteExpenseMutation,
  ];

  @override
  final String wireName = r'$DeleteExpenseMutation';

  @override
  Object serialize(
    Serializers serializers,
    $DeleteExpenseMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(DeleteExpenseMutation),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required DeleteExpenseMutationBuilder result,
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
  $DeleteExpenseMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $DeleteExpenseMutationBuilder();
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
