//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/split_method.dart';
import 'package:schplitt_api/src/model/share_request.dart';
import 'package:schplitt_api/src/model/payer_request.dart';
import 'package:schplitt_api/src/model/date.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'create_expense_request.g.dart';

/// CreateExpenseRequest
///
/// Properties:
/// * [title] - 1 to 200 characters.
/// * [categoryId] - A built-in category or one of the group's own.
/// * [spentOn] - The day the money was spent.
/// * [amount] - What was paid, in minor units of `currency`: 1 to 10^12.
/// * [currency] - ISO 4217 code.
/// * [exchangeRate] - Only if `currency` is not the group's base currency: how many units of the base currency one unit of `currency` is worth, as a decimal string with at most 10 decimal places. Left out, the expense gets the ECB reference rate of `spentOn` (see `getExchangeRate`); if the server has none, `exchange_rate_required`.
/// * [payers] - Everyone who paid, each once with a positive amount; the amounts add up to `amount`. One payer pays it all.
/// * [splitMethod]
/// * [shares] - Everyone who shares the expense, each once.
/// * [note] - Up to 2000 characters; may span lines.
@BuiltValue()
abstract class CreateExpenseRequest
    implements Built<CreateExpenseRequest, CreateExpenseRequestBuilder> {
  /// 1 to 200 characters.
  @BuiltValueField(wireName: r'title')
  String get title;

  /// A built-in category or one of the group's own.
  @BuiltValueField(wireName: r'categoryId')
  String? get categoryId;

  /// The day the money was spent.
  @BuiltValueField(wireName: r'spentOn')
  Date get spentOn;

  /// What was paid, in minor units of `currency`: 1 to 10^12.
  @BuiltValueField(wireName: r'amount')
  int get amount;

  /// ISO 4217 code.
  @BuiltValueField(wireName: r'currency')
  String get currency;

  /// Only if `currency` is not the group's base currency: how many units of the base currency one unit of `currency` is worth, as a decimal string with at most 10 decimal places. Left out, the expense gets the ECB reference rate of `spentOn` (see `getExchangeRate`); if the server has none, `exchange_rate_required`.
  @BuiltValueField(wireName: r'exchangeRate')
  String? get exchangeRate;

  /// Everyone who paid, each once with a positive amount; the amounts add up to `amount`. One payer pays it all.
  @BuiltValueField(wireName: r'payers')
  BuiltList<PayerRequest> get payers;

  @BuiltValueField(wireName: r'splitMethod')
  SplitMethod get splitMethod;
  // enum splitMethodEnum {  equal,  shares,  percent,  exact,  };

  /// Everyone who shares the expense, each once.
  @BuiltValueField(wireName: r'shares')
  BuiltList<ShareRequest> get shares;

  /// Up to 2000 characters; may span lines.
  @BuiltValueField(wireName: r'note')
  String? get note;

  CreateExpenseRequest._();

  factory CreateExpenseRequest([void updates(CreateExpenseRequestBuilder b)]) =
      _$CreateExpenseRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CreateExpenseRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CreateExpenseRequest> get serializer =>
      _$CreateExpenseRequestSerializer();
}

class _$CreateExpenseRequestSerializer
    implements PrimitiveSerializer<CreateExpenseRequest> {
  @override
  final Iterable<Type> types = const [
    CreateExpenseRequest,
    _$CreateExpenseRequest,
  ];

  @override
  final String wireName = r'CreateExpenseRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CreateExpenseRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'title';
    yield serializers.serialize(
      object.title,
      specifiedType: const FullType(String),
    );
    if (object.categoryId != null) {
      yield r'categoryId';
      yield serializers.serialize(
        object.categoryId,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'spentOn';
    yield serializers.serialize(
      object.spentOn,
      specifiedType: const FullType(Date),
    );
    yield r'amount';
    yield serializers.serialize(
      object.amount,
      specifiedType: const FullType(int),
    );
    yield r'currency';
    yield serializers.serialize(
      object.currency,
      specifiedType: const FullType(String),
    );
    if (object.exchangeRate != null) {
      yield r'exchangeRate';
      yield serializers.serialize(
        object.exchangeRate,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'payers';
    yield serializers.serialize(
      object.payers,
      specifiedType: const FullType(BuiltList, [FullType(PayerRequest)]),
    );
    yield r'splitMethod';
    yield serializers.serialize(
      object.splitMethod,
      specifiedType: const FullType(SplitMethod),
    );
    yield r'shares';
    yield serializers.serialize(
      object.shares,
      specifiedType: const FullType(BuiltList, [FullType(ShareRequest)]),
    );
    if (object.note != null) {
      yield r'note';
      yield serializers.serialize(
        object.note,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    CreateExpenseRequest object, {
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
    required CreateExpenseRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'title':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.title = valueDes;
          break;
        case r'categoryId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.categoryId = valueDes;
          break;
        case r'spentOn':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(Date),
          ) as Date;
          result.spentOn = valueDes;
          break;
        case r'amount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.amount = valueDes;
          break;
        case r'currency':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.currency = valueDes;
          break;
        case r'exchangeRate':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.exchangeRate = valueDes;
          break;
        case r'payers':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(PayerRequest)]),
          ) as BuiltList<PayerRequest>;
          result.payers.replace(valueDes);
          break;
        case r'splitMethod':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SplitMethod),
          ) as SplitMethod;
          result.splitMethod = valueDes;
          break;
        case r'shares':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(ShareRequest)]),
          ) as BuiltList<ShareRequest>;
          result.shares.replace(valueDes);
          break;
        case r'note':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.note = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CreateExpenseRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CreateExpenseRequestBuilder();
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
