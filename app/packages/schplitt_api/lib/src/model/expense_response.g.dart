// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'expense_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class ExpenseResponseBuilder {
  void replace(ExpenseResponse other);
  void update(void Function(ExpenseResponseBuilder) updates);
  String? get id;
  set id(String? id);

  String? get title;
  set title(String? title);

  String? get categoryId;
  set categoryId(String? categoryId);

  Date? get spentOn;
  set spentOn(Date? spentOn);

  int? get amount;
  set amount(int? amount);

  String? get currency;
  set currency(String? currency);

  String? get exchangeRate;
  set exchangeRate(String? exchangeRate);

  ExchangeRateSource? get rateSource;
  set rateSource(ExchangeRateSource? rateSource);

  int? get baseAmount;
  set baseAmount(int? baseAmount);

  ListBuilder<PayerResponse> get payers;
  set payers(ListBuilder<PayerResponse>? payers);

  SplitMethod? get splitMethod;
  set splitMethod(SplitMethod? splitMethod);

  ListBuilder<ShareResponse> get shares;
  set shares(ListBuilder<ShareResponse>? shares);

  String? get note;
  set note(String? note);

  String? get createdBy;
  set createdBy(String? createdBy);

  int? get version;
  set version(int? version);

  int? get receiptCount;
  set receiptCount(int? receiptCount);
}

class _$$ExpenseResponse extends $ExpenseResponse {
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

  factory _$$ExpenseResponse([
    void Function($ExpenseResponseBuilder)? updates,
  ]) => ($ExpenseResponseBuilder()..update(updates))._build();

  _$$ExpenseResponse._({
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
  $ExpenseResponse rebuild(void Function($ExpenseResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  $ExpenseResponseBuilder toBuilder() =>
      $ExpenseResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $ExpenseResponse &&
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
    return (newBuiltValueToStringHelper(r'$ExpenseResponse')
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

class $ExpenseResponseBuilder
    implements
        Builder<$ExpenseResponse, $ExpenseResponseBuilder>,
        ExpenseResponseBuilder {
  _$$ExpenseResponse? _$v;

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

  $ExpenseResponseBuilder() {
    $ExpenseResponse._defaults(this);
  }

  $ExpenseResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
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
  void replace(covariant $ExpenseResponse other) {
    _$v = other as _$$ExpenseResponse;
  }

  @override
  void update(void Function($ExpenseResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $ExpenseResponse build() => _build();

  _$$ExpenseResponse _build() {
    _$$ExpenseResponse _$result;
    try {
      _$result =
          _$v ??
          _$$ExpenseResponse._(
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'$ExpenseResponse',
              'id',
            ),
            title: BuiltValueNullFieldError.checkNotNull(
              title,
              r'$ExpenseResponse',
              'title',
            ),
            categoryId: categoryId,
            spentOn: BuiltValueNullFieldError.checkNotNull(
              spentOn,
              r'$ExpenseResponse',
              'spentOn',
            ),
            amount: BuiltValueNullFieldError.checkNotNull(
              amount,
              r'$ExpenseResponse',
              'amount',
            ),
            currency: BuiltValueNullFieldError.checkNotNull(
              currency,
              r'$ExpenseResponse',
              'currency',
            ),
            exchangeRate: exchangeRate,
            rateSource: rateSource,
            baseAmount: BuiltValueNullFieldError.checkNotNull(
              baseAmount,
              r'$ExpenseResponse',
              'baseAmount',
            ),
            payers: payers.build(),
            splitMethod: BuiltValueNullFieldError.checkNotNull(
              splitMethod,
              r'$ExpenseResponse',
              'splitMethod',
            ),
            shares: shares.build(),
            note: note,
            createdBy: createdBy,
            version: BuiltValueNullFieldError.checkNotNull(
              version,
              r'$ExpenseResponse',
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
          r'$ExpenseResponse',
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
