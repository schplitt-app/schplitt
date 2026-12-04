// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_expense_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$UpdateExpenseRequest extends UpdateExpenseRequest {
  @override
  final int version;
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

  factory _$UpdateExpenseRequest([
    void Function(UpdateExpenseRequestBuilder)? updates,
  ]) => (UpdateExpenseRequestBuilder()..update(updates))._build();

  _$UpdateExpenseRequest._({
    required this.version,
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
  UpdateExpenseRequest rebuild(
    void Function(UpdateExpenseRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  UpdateExpenseRequestBuilder toBuilder() =>
      UpdateExpenseRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is UpdateExpenseRequest &&
        version == other.version &&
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
    _$hash = $jc(_$hash, version.hashCode);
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
    return (newBuiltValueToStringHelper(r'UpdateExpenseRequest')
          ..add('version', version)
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

class UpdateExpenseRequestBuilder
    implements Builder<UpdateExpenseRequest, UpdateExpenseRequestBuilder> {
  _$UpdateExpenseRequest? _$v;

  int? _version;
  int? get version => _$this._version;
  set version(int? version) => _$this._version = version;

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

  UpdateExpenseRequestBuilder() {
    UpdateExpenseRequest._defaults(this);
  }

  UpdateExpenseRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _version = $v.version;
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
  void replace(UpdateExpenseRequest other) {
    _$v = other as _$UpdateExpenseRequest;
  }

  @override
  void update(void Function(UpdateExpenseRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  UpdateExpenseRequest build() => _build();

  _$UpdateExpenseRequest _build() {
    _$UpdateExpenseRequest _$result;
    try {
      _$result =
          _$v ??
          _$UpdateExpenseRequest._(
            version: BuiltValueNullFieldError.checkNotNull(
              version,
              r'UpdateExpenseRequest',
              'version',
            ),
            title: BuiltValueNullFieldError.checkNotNull(
              title,
              r'UpdateExpenseRequest',
              'title',
            ),
            categoryId: categoryId,
            spentOn: BuiltValueNullFieldError.checkNotNull(
              spentOn,
              r'UpdateExpenseRequest',
              'spentOn',
            ),
            amount: BuiltValueNullFieldError.checkNotNull(
              amount,
              r'UpdateExpenseRequest',
              'amount',
            ),
            currency: BuiltValueNullFieldError.checkNotNull(
              currency,
              r'UpdateExpenseRequest',
              'currency',
            ),
            exchangeRate: exchangeRate,
            payers: payers.build(),
            splitMethod: BuiltValueNullFieldError.checkNotNull(
              splitMethod,
              r'UpdateExpenseRequest',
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
          r'UpdateExpenseRequest',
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
