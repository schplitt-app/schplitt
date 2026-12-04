//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/create_expense_request.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'create_expense_mutation.g.dart';

/// CreateExpenseMutation
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [expenseId]
/// * [expense]
@BuiltValue(instantiable: false)
abstract class CreateExpenseMutation {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'groupId')
  String get groupId;

  @BuiltValueField(wireName: r'expenseId')
  String get expenseId;

  @BuiltValueField(wireName: r'expense')
  CreateExpenseRequest get expense;

  @BuiltValueSerializer(custom: true)
  static Serializer<CreateExpenseMutation> get serializer =>
      _$CreateExpenseMutationSerializer();
}

class _$CreateExpenseMutationSerializer
    implements PrimitiveSerializer<CreateExpenseMutation> {
  @override
  final Iterable<Type> types = const [CreateExpenseMutation];

  @override
  final String wireName = r'CreateExpenseMutation';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CreateExpenseMutation object, {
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
      specifiedType: const FullType(CreateExpenseRequest),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    CreateExpenseMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  CreateExpenseMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($CreateExpenseMutation),
    ) as $CreateExpenseMutation;
  }
}

/// a concrete implementation of [CreateExpenseMutation], since [CreateExpenseMutation] is not instantiable
@BuiltValue(instantiable: true)
abstract class $CreateExpenseMutation
    implements
        CreateExpenseMutation,
        Built<$CreateExpenseMutation, $CreateExpenseMutationBuilder> {
  $CreateExpenseMutation._();

  factory $CreateExpenseMutation([
    void Function($CreateExpenseMutationBuilder)? updates,
  ]) = _$$CreateExpenseMutation;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($CreateExpenseMutationBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$CreateExpenseMutation> get serializer =>
      _$$CreateExpenseMutationSerializer();
}

class _$$CreateExpenseMutationSerializer
    implements PrimitiveSerializer<$CreateExpenseMutation> {
  @override
  final Iterable<Type> types = const [
    $CreateExpenseMutation,
    _$$CreateExpenseMutation,
  ];

  @override
  final String wireName = r'$CreateExpenseMutation';

  @override
  Object serialize(
    Serializers serializers,
    $CreateExpenseMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(CreateExpenseMutation),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required CreateExpenseMutationBuilder result,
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
            specifiedType: const FullType(CreateExpenseRequest),
          ) as CreateExpenseRequest;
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
  $CreateExpenseMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $CreateExpenseMutationBuilder();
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
