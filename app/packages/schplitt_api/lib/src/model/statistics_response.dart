//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/category_sum_response.dart';
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/month_sum_response.dart';
import 'package:schplitt_api/src/model/member_sum_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'statistics_response.g.dart';

/// StatisticsResponse
///
/// Properties:
/// * [currency] - The group's base currency; all amounts are in it.
/// * [total] - The sum of the expenses that counted, or of the member's shares of them.
/// * [categories] - Largest first; equal sums by category ID, expenses without a category last. Categories with nothing are left out.
/// * [months] - Oldest first; months with nothing are left out.
/// * [members] - Ordered by member ID; members with nothing are left out. Without `member`, both what they paid and their shares add up to `total`.
@BuiltValue()
abstract class StatisticsResponse
    implements Built<StatisticsResponse, StatisticsResponseBuilder> {
  /// The group's base currency; all amounts are in it.
  @BuiltValueField(wireName: r'currency')
  String get currency;

  /// The sum of the expenses that counted, or of the member's shares of them.
  @BuiltValueField(wireName: r'total')
  int get total;

  /// Largest first; equal sums by category ID, expenses without a category last. Categories with nothing are left out.
  @BuiltValueField(wireName: r'categories')
  BuiltList<CategorySumResponse> get categories;

  /// Oldest first; months with nothing are left out.
  @BuiltValueField(wireName: r'months')
  BuiltList<MonthSumResponse> get months;

  /// Ordered by member ID; members with nothing are left out. Without `member`, both what they paid and their shares add up to `total`.
  @BuiltValueField(wireName: r'members')
  BuiltList<MemberSumResponse> get members;

  StatisticsResponse._();

  factory StatisticsResponse([void updates(StatisticsResponseBuilder b)]) =
      _$StatisticsResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(StatisticsResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<StatisticsResponse> get serializer =>
      _$StatisticsResponseSerializer();
}

class _$StatisticsResponseSerializer
    implements PrimitiveSerializer<StatisticsResponse> {
  @override
  final Iterable<Type> types = const [StatisticsResponse, _$StatisticsResponse];

  @override
  final String wireName = r'StatisticsResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    StatisticsResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'currency';
    yield serializers.serialize(
      object.currency,
      specifiedType: const FullType(String),
    );
    yield r'total';
    yield serializers.serialize(
      object.total,
      specifiedType: const FullType(int),
    );
    yield r'categories';
    yield serializers.serialize(
      object.categories,
      specifiedType: const FullType(BuiltList, [FullType(CategorySumResponse)]),
    );
    yield r'months';
    yield serializers.serialize(
      object.months,
      specifiedType: const FullType(BuiltList, [FullType(MonthSumResponse)]),
    );
    yield r'members';
    yield serializers.serialize(
      object.members,
      specifiedType: const FullType(BuiltList, [FullType(MemberSumResponse)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    StatisticsResponse object, {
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
    required StatisticsResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'currency':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.currency = valueDes;
          break;
        case r'total':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.total = valueDes;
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
        case r'months':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(MonthSumResponse),
            ]),
          ) as BuiltList<MonthSumResponse>;
          result.months.replace(valueDes);
          break;
        case r'members':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(MemberSumResponse),
            ]),
          ) as BuiltList<MemberSumResponse>;
          result.members.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  StatisticsResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = StatisticsResponseBuilder();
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
