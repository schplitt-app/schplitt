//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/category_sum_response.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'month_sum_response.g.dart';

/// What counted in one calendar month.
///
/// Properties:
/// * [month]
/// * [amount] - In minor units of the base currency.
/// * [categories] - Ordered like the categories of the whole response.
@BuiltValue()
abstract class MonthSumResponse
    implements Built<MonthSumResponse, MonthSumResponseBuilder> {
  @BuiltValueField(wireName: r'month')
  String get month;

  /// In minor units of the base currency.
  @BuiltValueField(wireName: r'amount')
  int get amount;

  /// Ordered like the categories of the whole response.
  @BuiltValueField(wireName: r'categories')
  BuiltList<CategorySumResponse> get categories;

  MonthSumResponse._();

  factory MonthSumResponse([void updates(MonthSumResponseBuilder b)]) =
      _$MonthSumResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MonthSumResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MonthSumResponse> get serializer =>
      _$MonthSumResponseSerializer();
}

class _$MonthSumResponseSerializer
    implements PrimitiveSerializer<MonthSumResponse> {
  @override
  final Iterable<Type> types = const [MonthSumResponse, _$MonthSumResponse];

  @override
  final String wireName = r'MonthSumResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MonthSumResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'month';
    yield serializers.serialize(
      object.month,
      specifiedType: const FullType(String),
    );
    yield r'amount';
    yield serializers.serialize(
      object.amount,
      specifiedType: const FullType(int),
    );
    yield r'categories';
    yield serializers.serialize(
      object.categories,
      specifiedType: const FullType(BuiltList, [FullType(CategorySumResponse)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    MonthSumResponse object, {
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
    required MonthSumResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'month':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.month = valueDes;
          break;
        case r'amount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.amount = valueDes;
          break;
        case r'categories':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(CategorySumResponse),
            ]),
          ) as BuiltList<CategorySumResponse>;
          result.categories.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  MonthSumResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MonthSumResponseBuilder();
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
