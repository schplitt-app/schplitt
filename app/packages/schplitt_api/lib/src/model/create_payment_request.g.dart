// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_payment_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CreatePaymentRequest extends CreatePaymentRequest {
  @override
  final String fromMemberId;
  @override
  final String toMemberId;
  @override
  final int amount;
  @override
  final String currency;
  @override
  final String? exchangeRate;
  @override
  final Date paidOn;
  @override
  final String? note;

  factory _$CreatePaymentRequest([
    void Function(CreatePaymentRequestBuilder)? updates,
  ]) => (CreatePaymentRequestBuilder()..update(updates))._build();

  _$CreatePaymentRequest._({
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
    required this.currency,
    this.exchangeRate,
    required this.paidOn,
    this.note,
  }) : super._();
  @override
  CreatePaymentRequest rebuild(
    void Function(CreatePaymentRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  CreatePaymentRequestBuilder toBuilder() =>
      CreatePaymentRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CreatePaymentRequest &&
        fromMemberId == other.fromMemberId &&
        toMemberId == other.toMemberId &&
        amount == other.amount &&
        currency == other.currency &&
        exchangeRate == other.exchangeRate &&
        paidOn == other.paidOn &&
        note == other.note;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, fromMemberId.hashCode);
    _$hash = $jc(_$hash, toMemberId.hashCode);
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jc(_$hash, currency.hashCode);
    _$hash = $jc(_$hash, exchangeRate.hashCode);
    _$hash = $jc(_$hash, paidOn.hashCode);
    _$hash = $jc(_$hash, note.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CreatePaymentRequest')
          ..add('fromMemberId', fromMemberId)
          ..add('toMemberId', toMemberId)
          ..add('amount', amount)
          ..add('currency', currency)
          ..add('exchangeRate', exchangeRate)
          ..add('paidOn', paidOn)
          ..add('note', note))
        .toString();
  }
}

class CreatePaymentRequestBuilder
    implements Builder<CreatePaymentRequest, CreatePaymentRequestBuilder> {
  _$CreatePaymentRequest? _$v;

  String? _fromMemberId;
  String? get fromMemberId => _$this._fromMemberId;
  set fromMemberId(String? fromMemberId) => _$this._fromMemberId = fromMemberId;

  String? _toMemberId;
  String? get toMemberId => _$this._toMemberId;
  set toMemberId(String? toMemberId) => _$this._toMemberId = toMemberId;

  int? _amount;
  int? get amount => _$this._amount;
  set amount(int? amount) => _$this._amount = amount;

  String? _currency;
  String? get currency => _$this._currency;
  set currency(String? currency) => _$this._currency = currency;

  String? _exchangeRate;
  String? get exchangeRate => _$this._exchangeRate;
  set exchangeRate(String? exchangeRate) => _$this._exchangeRate = exchangeRate;

  Date? _paidOn;
  Date? get paidOn => _$this._paidOn;
  set paidOn(Date? paidOn) => _$this._paidOn = paidOn;

  String? _note;
  String? get note => _$this._note;
  set note(String? note) => _$this._note = note;

  CreatePaymentRequestBuilder() {
    CreatePaymentRequest._defaults(this);
  }

  CreatePaymentRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _fromMemberId = $v.fromMemberId;
      _toMemberId = $v.toMemberId;
      _amount = $v.amount;
      _currency = $v.currency;
      _exchangeRate = $v.exchangeRate;
      _paidOn = $v.paidOn;
      _note = $v.note;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CreatePaymentRequest other) {
    _$v = other as _$CreatePaymentRequest;
  }

  @override
  void update(void Function(CreatePaymentRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CreatePaymentRequest build() => _build();

  _$CreatePaymentRequest _build() {
    final _$result =
        _$v ??
        _$CreatePaymentRequest._(
          fromMemberId: BuiltValueNullFieldError.checkNotNull(
            fromMemberId,
            r'CreatePaymentRequest',
            'fromMemberId',
          ),
          toMemberId: BuiltValueNullFieldError.checkNotNull(
            toMemberId,
            r'CreatePaymentRequest',
            'toMemberId',
          ),
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'CreatePaymentRequest',
            'amount',
          ),
          currency: BuiltValueNullFieldError.checkNotNull(
            currency,
            r'CreatePaymentRequest',
            'currency',
          ),
          exchangeRate: exchangeRate,
          paidOn: BuiltValueNullFieldError.checkNotNull(
            paidOn,
            r'CreatePaymentRequest',
            'paidOn',
          ),
          note: note,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
