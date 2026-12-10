// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'entry_response_one_of.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const EntryResponseOneOfTypeEnum _$entryResponseOneOfTypeEnum_expense =
    const EntryResponseOneOfTypeEnum._('expense');

EntryResponseOneOfTypeEnum _$entryResponseOneOfTypeEnumValueOf(String name) {
  switch (name) {
    case 'expense':
      return _$entryResponseOneOfTypeEnum_expense;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<EntryResponseOneOfTypeEnum> _$entryResponseOneOfTypeEnumValues =
    BuiltSet<EntryResponseOneOfTypeEnum>(const <EntryResponseOneOfTypeEnum>[
      _$entryResponseOneOfTypeEnum_expense,
    ]);

Serializer<EntryResponseOneOfTypeEnum> _$entryResponseOneOfTypeEnumSerializer =
    _$EntryResponseOneOfTypeEnumSerializer();

class _$EntryResponseOneOfTypeEnumSerializer
    implements PrimitiveSerializer<EntryResponseOneOfTypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'expense': 'expense',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'expense': 'expense',
  };

  @override
  final Iterable<Type> types = const <Type>[EntryResponseOneOfTypeEnum];
  @override
  final String wireName = 'EntryResponseOneOfTypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    EntryResponseOneOfTypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  EntryResponseOneOfTypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => EntryResponseOneOfTypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$EntryResponseOneOf extends EntryResponseOneOf {
  @override
  final EntryResponseOneOfTypeEnum type;
  @override
  final String id;
  @override
  final String title;
  @override
  final String? categoryId;
  @override
  final Date spentOn;
  @override
  final int amount;
  @override
  final String currency;
  @override
  final String? exchangeRate;
  @override
  final ExchangeRateSource? rateSource;
  @override
  final int baseAmount;
  @override
  final BuiltList<PayerResponse> payers;
  @override
  final SplitMethod splitMethod;
  @override
  final BuiltList<ShareResponse> shares;
  @override
  final String? note;
  @override
  final String? createdBy;
  @override
  final int version;
  @override
  final int? receiptCount;

  factory _$EntryResponseOneOf([
    void Function(EntryResponseOneOfBuilder)? updates,
  ]) => (EntryResponseOneOfBuilder()..update(updates))._build();

  _$EntryResponseOneOf._({
    required this.type,
    required this.id,
    required this.title,
    this.categoryId,
    required this.spentOn,
    required this.amount,
    required this.currency,
    this.exchangeRate,
    this.rateSource,
    required this.baseAmount,
    required this.payers,
    required this.splitMethod,
    required this.shares,
    this.note,
    this.createdBy,
    required this.version,
    this.receiptCount,
  }) : super._();
  @override
  EntryResponseOneOf rebuild(
    void Function(EntryResponseOneOfBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  EntryResponseOneOfBuilder toBuilder() =>
      EntryResponseOneOfBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is EntryResponseOneOf &&
        type == other.type &&
        id == other.id &&
        title == other.title &&
        categoryId == other.categoryId &&
        spentOn == other.spentOn &&
        amount == other.amount &&
        currency == other.currency &&
        exchangeRate == other.exchangeRate &&
        rateSource == other.rateSource &&
        baseAmount == other.baseAmount &&
        payers == other.payers &&
        splitMethod == other.splitMethod &&
        shares == other.shares &&
        note == other.note &&
        createdBy == other.createdBy &&
        version == other.version &&
        receiptCount == other.receiptCount;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, title.hashCode);
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jc(_$hash, spentOn.hashCode);
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jc(_$hash, currency.hashCode);
    _$hash = $jc(_$hash, exchangeRate.hashCode);
    _$hash = $jc(_$hash, rateSource.hashCode);
    _$hash = $jc(_$hash, baseAmount.hashCode);
    _$hash = $jc(_$hash, payers.hashCode);
    _$hash = $jc(_$hash, splitMethod.hashCode);
    _$hash = $jc(_$hash, shares.hashCode);
    _$hash = $jc(_$hash, note.hashCode);
    _$hash = $jc(_$hash, createdBy.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jc(_$hash, receiptCount.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'EntryResponseOneOf')
          ..add('type', type)
          ..add('id', id)
          ..add('title', title)
          ..add('categoryId', categoryId)
          ..add('spentOn', spentOn)
          ..add('amount', amount)
          ..add('currency', currency)
          ..add('exchangeRate', exchangeRate)
          ..add('rateSource', rateSource)
          ..add('baseAmount', baseAmount)
          ..add('payers', payers)
          ..add('splitMethod', splitMethod)
          ..add('shares', shares)
          ..add('note', note)
          ..add('createdBy', createdBy)
          ..add('version', version)
          ..add('receiptCount', receiptCount))
        .toString();
  }
}

class EntryResponseOneOfBuilder
    implements
        Builder<EntryResponseOneOf, EntryResponseOneOfBuilder>,
        ExpenseResponseBuilder {
  _$EntryResponseOneOf? _$v;

  EntryResponseOneOfTypeEnum? _type;
  EntryResponseOneOfTypeEnum? get type => _$this._type;
  set type(covariant EntryResponseOneOfTypeEnum? type) => _$this._type = type;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

  String? _title;
  String? get title => _$this._title;
  set title(covariant String? title) => _$this._title = title;

  String? _categoryId;
  String? get categoryId => _$this._categoryId;
  set categoryId(covariant String? categoryId) =>
      _$this._categoryId = categoryId;

  Date? _spentOn;
  Date? get spentOn => _$this._spentOn;
  set spentOn(covariant Date? spentOn) => _$this._spentOn = spentOn;

  int? _amount;
  int? get amount => _$this._amount;
  set amount(covariant int? amount) => _$this._amount = amount;

  String? _currency;
  String? get currency => _$this._currency;
  set currency(covariant String? currency) => _$this._currency = currency;

  String? _exchangeRate;
  String? get exchangeRate => _$this._exchangeRate;
  set exchangeRate(covariant String? exchangeRate) =>
      _$this._exchangeRate = exchangeRate;

  ExchangeRateSource? _rateSource;
  ExchangeRateSource? get rateSource => _$this._rateSource;
  set rateSource(covariant ExchangeRateSource? rateSource) =>
      _$this._rateSource = rateSource;

  int? _baseAmount;
  int? get baseAmount => _$this._baseAmount;
  set baseAmount(covariant int? baseAmount) => _$this._baseAmount = baseAmount;

  ListBuilder<PayerResponse>? _payers;
  ListBuilder<PayerResponse> get payers =>
      _$this._payers ??= ListBuilder<PayerResponse>();
  set payers(covariant ListBuilder<PayerResponse>? payers) =>
      _$this._payers = payers;

  SplitMethod? _splitMethod;
  SplitMethod? get splitMethod => _$this._splitMethod;
  set splitMethod(covariant SplitMethod? splitMethod) =>
      _$this._splitMethod = splitMethod;

  ListBuilder<ShareResponse>? _shares;
  ListBuilder<ShareResponse> get shares =>
      _$this._shares ??= ListBuilder<ShareResponse>();
  set shares(covariant ListBuilder<ShareResponse>? shares) =>
      _$this._shares = shares;

  String? _note;
  String? get note => _$this._note;
  set note(covariant String? note) => _$this._note = note;

  String? _createdBy;
  String? get createdBy => _$this._createdBy;
  set createdBy(covariant String? createdBy) => _$this._createdBy = createdBy;

  int? _version;
  int? get version => _$this._version;
  set version(covariant int? version) => _$this._version = version;

  int? _receiptCount;
  int? get receiptCount => _$this._receiptCount;
  set receiptCount(covariant int? receiptCount) =>
      _$this._receiptCount = receiptCount;

  EntryResponseOneOfBuilder() {
    EntryResponseOneOf._defaults(this);
  }

  EntryResponseOneOfBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _id = $v.id;
      _title = $v.title;
      _categoryId = $v.categoryId;
      _spentOn = $v.spentOn;
      _amount = $v.amount;
      _currency = $v.currency;
      _exchangeRate = $v.exchangeRate;
      _rateSource = $v.rateSource;
      _baseAmount = $v.baseAmount;
      _payers = $v.payers.toBuilder();
      _splitMethod = $v.splitMethod;
      _shares = $v.shares.toBuilder();
      _note = $v.note;
      _createdBy = $v.createdBy;
      _version = $v.version;
      _receiptCount = $v.receiptCount;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant EntryResponseOneOf other) {
    _$v = other as _$EntryResponseOneOf;
  }

  @override
  void update(void Function(EntryResponseOneOfBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  EntryResponseOneOf build() => _build();

  _$EntryResponseOneOf _build() {
    _$EntryResponseOneOf _$result;
    try {
      _$result =
          _$v ??
          _$EntryResponseOneOf._(
            type: BuiltValueNullFieldError.checkNotNull(
              type,
              r'EntryResponseOneOf',
              'type',
            ),
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'EntryResponseOneOf',
              'id',
            ),
            title: BuiltValueNullFieldError.checkNotNull(
              title,
              r'EntryResponseOneOf',
              'title',
            ),
            categoryId: categoryId,
            spentOn: BuiltValueNullFieldError.checkNotNull(
              spentOn,
              r'EntryResponseOneOf',
              'spentOn',
            ),
            amount: BuiltValueNullFieldError.checkNotNull(
              amount,
              r'EntryResponseOneOf',
              'amount',
            ),
            currency: BuiltValueNullFieldError.checkNotNull(
              currency,
              r'EntryResponseOneOf',
              'currency',
            ),
            exchangeRate: exchangeRate,
            rateSource: rateSource,
            baseAmount: BuiltValueNullFieldError.checkNotNull(
              baseAmount,
              r'EntryResponseOneOf',
              'baseAmount',
            ),
            payers: payers.build(),
            splitMethod: BuiltValueNullFieldError.checkNotNull(
              splitMethod,
              r'EntryResponseOneOf',
              'splitMethod',
            ),
            shares: shares.build(),
            note: note,
            createdBy: createdBy,
            version: BuiltValueNullFieldError.checkNotNull(
              version,
              r'EntryResponseOneOf',
              'version',
            ),
            receiptCount: receiptCount,
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'payers';
        payers.build();

        _$failedField = 'shares';
        shares.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'EntryResponseOneOf',
          _$failedField,
          e.toString(),
        );
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
