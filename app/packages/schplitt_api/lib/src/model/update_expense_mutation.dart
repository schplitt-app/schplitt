//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/update_expense_request.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'update_expense_mutation.g.dart';

/// UpdateExpenseMutation
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [expenseId]
/// * [expense]
@BuiltValue(instantiable: false)
abstract class UpdateExpenseMutation {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'groupId')
  String get groupId;

  @BuiltValueField(wireName: r'expenseId')
  String get expenseId;

  @BuiltValueField(wireName: r'expense')
  UpdateExpenseRequest get expense;

  @BuiltValueSerializer(custom: true)
  static Serializer<UpdateExpenseMutation> get serializer =>
      _$UpdateExpenseMutationSerializer();
}

class _$UpdateExpenseMutationSerializer
    implements PrimitiveSerializer<UpdateExpenseMutation> {
  @override
  final Iterable<Type> types = const [UpdateExpenseMutation];

  @override
  final String wireName = r'UpdateExpenseMutation';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    UpdateExpenseMutation object, {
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
    yield r'expense';
    yield serializers.serialize(
      object.expense,
      specifiedType: const FullType(UpdateExpenseRequest),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    UpdateExpenseMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  UpdateExpenseMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($UpdateExpenseMutation),
    ) as $UpdateExpenseMutation;
  }
}

/// a concrete implementation of [UpdateExpenseMutation], since [UpdateExpenseMutation] is not instantiable
@BuiltValue(instantiable: true)
abstract class $UpdateExpenseMutation
    implements
        UpdateExpenseMutation,
        Built<$UpdateExpenseMutation, $UpdateExpenseMutationBuilder> {
  $UpdateExpenseMutation._();

  factory $UpdateExpenseMutation([
    void Function($UpdateExpenseMutationBuilder)? updates,
  ]) = _$$UpdateExpenseMutation;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($UpdateExpenseMutationBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$UpdateExpenseMutation> get serializer =>
      _$$UpdateExpenseMutationSerializer();
}

class _$$UpdateExpenseMutationSerializer
    implements PrimitiveSerializer<$UpdateExpenseMutation> {
  @override
  final Iterable<Type> types = const [
    $UpdateExpenseMutation,
    _$$UpdateExpenseMutation,
  ];

  @override
  final String wireName = r'$UpdateExpenseMutation';

  @override
  Object serialize(
    Serializers serializers,
    $UpdateExpenseMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(UpdateExpenseMutation),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required UpdateExpenseMutationBuilder result,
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
        case r'expense':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(UpdateExpenseRequest),
          ) as UpdateExpenseRequest;
          result.expense.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  $UpdateExpenseMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $UpdateExpenseMutationBuilder();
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
