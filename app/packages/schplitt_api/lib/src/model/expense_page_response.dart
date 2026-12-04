//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/expense_response.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'expense_page_response.g.dart';

/// A page of a group's expenses.
///
/// Properties:
/// * [expenses] - Newest first: by `spentOn`, then by ID.
/// * [nextCursor] - Pass it as `cursor` to get the next page; `null` on the last one.
@BuiltValue()
abstract class ExpensePageResponse
    implements Built<ExpensePageResponse, ExpensePageResponseBuilder> {
  /// Newest first: by `spentOn`, then by ID.
  @BuiltValueField(wireName: r'expenses')
  BuiltList<ExpenseResponse> get expenses;

  /// Pass it as `cursor` to get the next page; `null` on the last one.
  @BuiltValueField(wireName: r'nextCursor')
  String? get nextCursor;

  ExpensePageResponse._();

  factory ExpensePageResponse([void updates(ExpensePageResponseBuilder b)]) =
      _$ExpensePageResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ExpensePageResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ExpensePageResponse> get serializer =>
      _$ExpensePageResponseSerializer();
}

class _$ExpensePageResponseSerializer
    implements PrimitiveSerializer<ExpensePageResponse> {
  @override
  final Iterable<Type> types = const [
    ExpensePageResponse,
    _$ExpensePageResponse,
  ];

  @override
  final String wireName = r'ExpensePageResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ExpensePageResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'expenses';
    yield serializers.serialize(
      object.expenses,
      specifiedType: const FullType(BuiltList, [FullType(ExpenseResponse)]),
    );
    if (object.nextCursor != null) {
      yield r'nextCursor';
      yield serializers.serialize(
        object.nextCursor,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    ExpensePageResponse object, {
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
    required ExpensePageResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'expenses':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(ExpenseResponse),
            ]),
          ) as BuiltList<ExpenseResponse>;
          result.expenses.replace(valueDes);
          break;
        case r'nextCursor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.nextCursor = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ExpensePageResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ExpensePageResponseBuilder();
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
