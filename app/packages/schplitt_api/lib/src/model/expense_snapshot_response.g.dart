// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'expense_snapshot_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class ExpenseSnapshotResponseBuilder {
  void replace(ExpenseSnapshotResponse other);
  void update(void Function(ExpenseSnapshotResponseBuilder) updates);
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

  int? get baseAmount;
  set baseAmount(int? baseAmount);

  SplitMethod? get splitMethod;
  set splitMethod(SplitMethod? splitMethod);

  String? get note;
  set note(String? note);

  ListBuilder<SnapshotPayerResponse> get payers;
  set payers(ListBuilder<SnapshotPayerResponse>? payers);

  ListBuilder<SnapshotShareResponse> get shares;
  set shares(ListBuilder<SnapshotShareResponse>? shares);
}

class _$$ExpenseSnapshotResponse extends $ExpenseSnapshotResponse {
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
  final int baseAmount;
  @override
  final SplitMethod splitMethod;
  @override
  final String? note;
  @override
  final BuiltList<SnapshotPayerResponse> payers;
  @override
  final BuiltList<SnapshotShareResponse> shares;

  factory _$$ExpenseSnapshotResponse([
    void Function($ExpenseSnapshotResponseBuilder)? updates,
  ]) => ($ExpenseSnapshotResponseBuilder()..update(updates))._build();

  _$$ExpenseSnapshotResponse._({
    required this.title,
    this.categoryId,
    required this.spentOn,
    required this.amount,
    required this.currency,
    this.exchangeRate,
    required this.baseAmount,
    required this.splitMethod,
    this.note,
    required this.payers,
    required this.shares,
  }) : super._();
  @override
  $ExpenseSnapshotResponse rebuild(
    void Function($ExpenseSnapshotResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $ExpenseSnapshotResponseBuilder toBuilder() =>
      $ExpenseSnapshotResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $ExpenseSnapshotResponse &&
        title == other.title &&
        categoryId == other.categoryId &&
        spentOn == other.spentOn &&
        amount == other.amount &&
        currency == other.currency &&
        exchangeRate == other.exchangeRate &&
        baseAmount == other.baseAmount &&
        splitMethod == other.splitMethod &&
        note == other.note &&
        payers == other.payers &&
        shares == other.shares;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, title.hashCode);
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jc(_$hash, spentOn.hashCode);
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jc(_$hash, currency.hashCode);
    _$hash = $jc(_$hash, exchangeRate.hashCode);
    _$hash = $jc(_$hash, baseAmount.hashCode);
    _$hash = $jc(_$hash, splitMethod.hashCode);
    _$hash = $jc(_$hash, note.hashCode);
    _$hash = $jc(_$hash, payers.hashCode);
    _$hash = $jc(_$hash, shares.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'$ExpenseSnapshotResponse')
          ..add('title', title)
          ..add('categoryId', categoryId)
          ..add('spentOn', spentOn)
          ..add('amount', amount)
          ..add('currency', currency)
          ..add('exchangeRate', exchangeRate)
          ..add('baseAmount', baseAmount)
          ..add('splitMethod', splitMethod)
          ..add('note', note)
          ..add('payers', payers)
          ..add('shares', shares))
        .toString();
  }
}

class $ExpenseSnapshotResponseBuilder
    implements
        Builder<$ExpenseSnapshotResponse, $ExpenseSnapshotResponseBuilder>,
        ExpenseSnapshotResponseBuilder {
  _$$ExpenseSnapshotResponse? _$v;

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

  int? _baseAmount;
  int? get baseAmount => _$this._baseAmount;
  set baseAmount(covariant int? baseAmount) => _$this._baseAmount = baseAmount;

  SplitMethod? _splitMethod;
  SplitMethod? get splitMethod => _$this._splitMethod;
  set splitMethod(covariant SplitMethod? splitMethod) =>
      _$this._splitMethod = splitMethod;

  String? _note;
  String? get note => _$this._note;
  set note(covariant String? note) => _$this._note = note;

  ListBuilder<SnapshotPayerResponse>? _payers;
  ListBuilder<SnapshotPayerResponse> get payers =>
      _$this._payers ??= ListBuilder<SnapshotPayerResponse>();
  set payers(covariant ListBuilder<SnapshotPayerResponse>? payers) =>
      _$this._payers = payers;

  ListBuilder<SnapshotShareResponse>? _shares;
  ListBuilder<SnapshotShareResponse> get shares =>
      _$this._shares ??= ListBuilder<SnapshotShareResponse>();
  set shares(covariant ListBuilder<SnapshotShareResponse>? shares) =>
      _$this._shares = shares;

  $ExpenseSnapshotResponseBuilder() {
    $ExpenseSnapshotResponse._defaults(this);
  }

  $ExpenseSnapshotResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _title = $v.title;
      _categoryId = $v.categoryId;
      _spentOn = $v.spentOn;
      _amount = $v.amount;
      _currency = $v.currency;
      _exchangeRate = $v.exchangeRate;
      _baseAmount = $v.baseAmount;
      _splitMethod = $v.splitMethod;
      _note = $v.note;
      _payers = $v.payers.toBuilder();
      _shares = $v.shares.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant $ExpenseSnapshotResponse other) {
    _$v = other as _$$ExpenseSnapshotResponse;
  }

  @override
  void update(void Function($ExpenseSnapshotResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $ExpenseSnapshotResponse build() => _build();

  _$$ExpenseSnapshotResponse _build() {
    _$$ExpenseSnapshotResponse _$result;
    try {
      _$result =
          _$v ??
          _$$ExpenseSnapshotResponse._(
            title: BuiltValueNullFieldError.checkNotNull(
              title,
              r'$ExpenseSnapshotResponse',
              'title',
            ),
            categoryId: categoryId,
            spentOn: BuiltValueNullFieldError.checkNotNull(
              spentOn,
              r'$ExpenseSnapshotResponse',
              'spentOn',
            ),
            amount: BuiltValueNullFieldError.checkNotNull(
              amount,
              r'$ExpenseSnapshotResponse',
              'amount',
            ),
            currency: BuiltValueNullFieldError.checkNotNull(
              currency,
              r'$ExpenseSnapshotResponse',
              'currency',
            ),
            exchangeRate: exchangeRate,
            baseAmount: BuiltValueNullFieldError.checkNotNull(
              baseAmount,
              r'$ExpenseSnapshotResponse',
              'baseAmount',
            ),
            splitMethod: BuiltValueNullFieldError.checkNotNull(
              splitMethod,
              r'$ExpenseSnapshotResponse',
              'splitMethod',
            ),
            note: note,
            payers: payers.build(),
            shares: shares.build(),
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
          r'$ExpenseSnapshotResponse',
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
