//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/share_response.dart';
import 'package:schplitt_api/src/model/expense_response.dart';
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/split_method.dart';
import 'package:schplitt_api/src/model/exchange_rate_source.dart';
import 'package:schplitt_api/src/model/payer_response.dart';
import 'package:schplitt_api/src/model/date.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'entry_response_one_of.g.dart';

/// EntryResponseOneOf
///
/// Properties:
/// * [id]
/// * [title]
/// * [categoryId]
/// * [spentOn]
/// * [amount] - In minor units of `currency`.
/// * [currency]
/// * [exchangeRate] - Set for expenses in a foreign currency: how many units of the base currency one unit of `currency` was worth.
/// * [rateSource]
/// * [baseAmount] - The amount in minor units of the group's base currency, converted once when the expense was saved.
/// * [payers] - Ordered by member ID; they add up to `amount` and `baseAmount`.
/// * [splitMethod]
/// * [shares] - Ordered by member ID; they add up to `amount` and `baseAmount`.
/// * [note]
/// * [createdBy] - The member who recorded it, also after they left; `null` once their account is deleted.
/// * [version] - Send it back when changing or deleting the expense.
/// * [receiptCount] - How many receipts it has (`…/expenses/{expenseId}/receipts`). A sync pull sends it as it was when the expense last changed: adding a receipt does not change the expense, so clients that sync count the receipts they hold instead. Servers before 0.1.0-rc.10 leave it out; read it as 0 then.
/// * [type]
@BuiltValue()
abstract class EntryResponseOneOf
    implements
        ExpenseResponse,
        Built<EntryResponseOneOf, EntryResponseOneOfBuilder> {
  @BuiltValueField(wireName: r'type')
  EntryResponseOneOfTypeEnum get type;
  // enum typeEnum {  expense,  };

  EntryResponseOneOf._();

  factory EntryResponseOneOf([void updates(EntryResponseOneOfBuilder b)]) =
      _$EntryResponseOneOf;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(EntryResponseOneOfBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<EntryResponseOneOf> get serializer =>
      _$EntryResponseOneOfSerializer();
}

class _$EntryResponseOneOfSerializer
    implements PrimitiveSerializer<EntryResponseOneOf> {
  @override
  final Iterable<Type> types = const [EntryResponseOneOf, _$EntryResponseOneOf];

  @override
  final String wireName = r'EntryResponseOneOf';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    EntryResponseOneOf object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    if (object.note != null) {
      yield r'note';
      yield serializers.serialize(
        object.note,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'amount';
    yield serializers.serialize(
      object.amount,
      specifiedType: const FullType(int),
    );
    yield r'spentOn';
    yield serializers.serialize(
      object.spentOn,
      specifiedType: const FullType(Date),
    );
    yield r'type';
    yield serializers.serialize(
      object.type,
      specifiedType: const FullType(EntryResponseOneOfTypeEnum),
    );
    yield r'title';
    yield serializers.serialize(
      object.title,
      specifiedType: const FullType(String),
    );
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
    if (object.rateSource != null) {
      yield r'rateSource';
      yield serializers.serialize(
        object.rateSource,
        specifiedType: const FullType.nullable(ExchangeRateSource),
      );
    }
    yield r'baseAmount';
    yield serializers.serialize(
      object.baseAmount,
      specifiedType: const FullType(int),
    );
    yield r'splitMethod';
    yield serializers.serialize(
      object.splitMethod,
      specifiedType: const FullType(SplitMethod),
    );
    yield r'payers';
    yield serializers.serialize(
      object.payers,
      specifiedType: const FullType(BuiltList, [FullType(PayerResponse)]),
    );
    yield r'shares';
    yield serializers.serialize(
      object.shares,
      specifiedType: const FullType(BuiltList, [FullType(ShareResponse)]),
    );
    if (object.exchangeRate != null) {
      yield r'exchangeRate';
      yield serializers.serialize(
        object.exchangeRate,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.createdBy != null) {
      yield r'createdBy';
      yield serializers.serialize(
        object.createdBy,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'currency';
    yield serializers.serialize(
      object.currency,
      specifiedType: const FullType(String),
    );
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    if (object.categoryId != null) {
      yield r'categoryId';
      yield serializers.serialize(
        object.categoryId,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.receiptCount != null) {
      yield r'receiptCount';
      yield serializers.serialize(
        object.receiptCount,
        specifiedType: const FullType.nullable(int),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    EntryResponseOneOf object, {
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
    required EntryResponseOneOfBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'note':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.note = valueDes;
          break;
        case r'amount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.amount = valueDes;
          break;
        case r'spentOn':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(Date),
          ) as Date;
          result.spentOn = valueDes;
          break;
        case r'type':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(EntryResponseOneOfTypeEnum),
          ) as EntryResponseOneOfTypeEnum;
          result.type = valueDes;
          break;
        case r'title':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.title = valueDes;
          break;
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
          break;
        case r'rateSource':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(ExchangeRateSource),
          ) as ExchangeRateSource?;
          if (valueDes == null) continue;
          result.rateSource = valueDes;
          break;
        case r'baseAmount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.baseAmount = valueDes;
          break;
        case r'splitMethod':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SplitMethod),
          ) as SplitMethod;
          result.splitMethod = valueDes;
          break;
        case r'payers':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(PayerResponse)]),
          ) as BuiltList<PayerResponse>;
          result.payers.replace(valueDes);
          break;
        case r'shares':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(ShareResponse)]),
          ) as BuiltList<ShareResponse>;
          result.shares.replace(valueDes);
          break;
        case r'exchangeRate':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.exchangeRate = valueDes;
          break;
        case r'createdBy':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.createdBy = valueDes;
          break;
        case r'currency':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.currency = valueDes;
          break;
        case r'id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.id = valueDes;
          break;
        case r'categoryId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.categoryId = valueDes;
          break;
        case r'receiptCount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(int),
          ) as int?;
          if (valueDes == null) continue;
          result.receiptCount = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  EntryResponseOneOf deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = EntryResponseOneOfBuilder();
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

class EntryResponseOneOfTypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'expense')
  static const EntryResponseOneOfTypeEnum expense =
      _$entryResponseOneOfTypeEnum_expense;

  static Serializer<EntryResponseOneOfTypeEnum> get serializer =>
      _$entryResponseOneOfTypeEnumSerializer;

  const EntryResponseOneOfTypeEnum._(String name) : super(name);

  static BuiltSet<EntryResponseOneOfTypeEnum> get values =>
      _$entryResponseOneOfTypeEnumValues;
  static EntryResponseOneOfTypeEnum valueOf(String name) =>
      _$entryResponseOneOfTypeEnumValueOf(name);
}
