// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_expense_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CreateExpenseRequest extends CreateExpenseRequest {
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
  final BuiltList<PayerRequest> payers;
  @override
  final SplitMethod splitMethod;
  @override
  final BuiltList<ShareRequest> shares;
  @override
  final String? note;

  factory _$CreateExpenseRequest([
    void Function(CreateExpenseRequestBuilder)? updates,
  ]) => (CreateExpenseRequestBuilder()..update(updates))._build();

  _$CreateExpenseRequest._({
    required this.title,
    this.categoryId,
    required this.spentOn,
    required this.amount,
    required this.currency,
    this.exchangeRate,
    required this.payers,
    required this.splitMethod,
    required this.shares,
    this.note,
  }) : super._();
  @override
  CreateExpenseRequest rebuild(
    void Function(CreateExpenseRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  CreateExpenseRequestBuilder toBuilder() =>
      CreateExpenseRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CreateExpenseRequest &&
        title == other.title &&
        categoryId == other.categoryId &&
        spentOn == other.spentOn &&
        amount == other.amount &&
        currency == other.currency &&
        exchangeRate == other.exchangeRate &&
        payers == other.payers &&
        splitMethod == other.splitMethod &&
        shares == other.shares &&
        note == other.note;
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
    _$hash = $jc(_$hash, payers.hashCode);
    _$hash = $jc(_$hash, splitMethod.hashCode);
    _$hash = $jc(_$hash, shares.hashCode);
    _$hash = $jc(_$hash, note.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CreateExpenseRequest')
          ..add('title', title)
          ..add('categoryId', categoryId)
          ..add('spentOn', spentOn)
          ..add('amount', amount)
          ..add('currency', currency)
          ..add('exchangeRate', exchangeRate)
          ..add('payers', payers)
          ..add('splitMethod', splitMethod)
          ..add('shares', shares)
          ..add('note', note))
        .toString();
  }
}

class CreateExpenseRequestBuilder
    implements Builder<CreateExpenseRequest, CreateExpenseRequestBuilder> {
  _$CreateExpenseRequest? _$v;

  String? _title;
  String? get title => _$this._title;
  set title(String? title) => _$this._title = title;

  String? _categoryId;
  String? get categoryId => _$this._categoryId;
  set categoryId(String? categoryId) => _$this._categoryId = categoryId;

  Date? _spentOn;
  Date? get spentOn => _$this._spentOn;
  set spentOn(Date? spentOn) => _$this._spentOn = spentOn;

  int? _amount;
  int? get amount => _$this._amount;
  set amount(int? amount) => _$this._amount = amount;

  String? _currency;
  String? get currency => _$this._currency;
  set currency(String? currency) => _$this._currency = currency;

  String? _exchangeRate;
  String? get exchangeRate => _$this._exchangeRate;
  set exchangeRate(String? exchangeRate) => _$this._exchangeRate = exchangeRate;

  ListBuilder<PayerRequest>? _payers;
  ListBuilder<PayerRequest> get payers =>
      _$this._payers ??= ListBuilder<PayerRequest>();
  set payers(ListBuilder<PayerRequest>? payers) => _$this._payers = payers;

  SplitMethod? _splitMethod;
  SplitMethod? get splitMethod => _$this._splitMethod;
  set splitMethod(SplitMethod? splitMethod) =>
      _$this._splitMethod = splitMethod;

  ListBuilder<ShareRequest>? _shares;
  ListBuilder<ShareRequest> get shares =>
      _$this._shares ??= ListBuilder<ShareRequest>();
  set shares(ListBuilder<ShareRequest>? shares) => _$this._shares = shares;

  String? _note;
  String? get note => _$this._note;
  set note(String? note) => _$this._note = note;

  CreateExpenseRequestBuilder() {
    CreateExpenseRequest._defaults(this);
  }

  CreateExpenseRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _title = $v.title;
      _categoryId = $v.categoryId;
      _spentOn = $v.spentOn;
      _amount = $v.amount;
      _currency = $v.currency;
      _exchangeRate = $v.exchangeRate;
      _payers = $v.payers.toBuilder();
      _splitMethod = $v.splitMethod;
      _shares = $v.shares.toBuilder();
      _note = $v.note;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CreateExpenseRequest other) {
    _$v = other as _$CreateExpenseRequest;
  }

  @override
  void update(void Function(CreateExpenseRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CreateExpenseRequest build() => _build();

  _$CreateExpenseRequest _build() {
    _$CreateExpenseRequest _$result;
    try {
      _$result =
          _$v ??
          _$CreateExpenseRequest._(
            title: BuiltValueNullFieldError.checkNotNull(
              title,
              r'CreateExpenseRequest',
              'title',
            ),
            categoryId: categoryId,
            spentOn: BuiltValueNullFieldError.checkNotNull(
              spentOn,
              r'CreateExpenseRequest',
              'spentOn',
            ),
            amount: BuiltValueNullFieldError.checkNotNull(
              amount,
              r'CreateExpenseRequest',
              'amount',
            ),
            currency: BuiltValueNullFieldError.checkNotNull(
              currency,
              r'CreateExpenseRequest',
              'currency',
            ),
            exchangeRate: exchangeRate,
            payers: payers.build(),
            splitMethod: BuiltValueNullFieldError.checkNotNull(
              splitMethod,
              r'CreateExpenseRequest',
              'splitMethod',
            ),
            shares: shares.build(),
            note: note,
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
          r'CreateExpenseRequest',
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
