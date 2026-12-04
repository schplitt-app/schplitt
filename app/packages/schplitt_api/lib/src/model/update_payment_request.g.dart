// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_payment_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$UpdatePaymentRequest extends UpdatePaymentRequest {
  @override
  final int version;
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

  factory _$UpdatePaymentRequest([
    void Function(UpdatePaymentRequestBuilder)? updates,
  ]) => (UpdatePaymentRequestBuilder()..update(updates))._build();

  _$UpdatePaymentRequest._({
    required this.version,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
    required this.currency,
    this.exchangeRate,
    required this.paidOn,
    this.note,
  }) : super._();
  @override
  UpdatePaymentRequest rebuild(
    void Function(UpdatePaymentRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  UpdatePaymentRequestBuilder toBuilder() =>
      UpdatePaymentRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is UpdatePaymentRequest &&
        version == other.version &&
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
    _$hash = $jc(_$hash, version.hashCode);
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
    return (newBuiltValueToStringHelper(r'UpdatePaymentRequest')
          ..add('version', version)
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

class UpdatePaymentRequestBuilder
    implements Builder<UpdatePaymentRequest, UpdatePaymentRequestBuilder> {
  _$UpdatePaymentRequest? _$v;

  int? _version;
  int? get version => _$this._version;
  set version(int? version) => _$this._version = version;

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

  UpdatePaymentRequestBuilder() {
    UpdatePaymentRequest._defaults(this);
  }

  UpdatePaymentRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _version = $v.version;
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
  void replace(UpdatePaymentRequest other) {
    _$v = other as _$UpdatePaymentRequest;
  }

  @override
  void update(void Function(UpdatePaymentRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  UpdatePaymentRequest build() => _build();

  _$UpdatePaymentRequest _build() {
    final _$result =
        _$v ??
        _$UpdatePaymentRequest._(
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'UpdatePaymentRequest',
            'version',
          ),
          fromMemberId: BuiltValueNullFieldError.checkNotNull(
            fromMemberId,
            r'UpdatePaymentRequest',
            'fromMemberId',
          ),
          toMemberId: BuiltValueNullFieldError.checkNotNull(
            toMemberId,
            r'UpdatePaymentRequest',
            'toMemberId',
          ),
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'UpdatePaymentRequest',
            'amount',
          ),
          currency: BuiltValueNullFieldError.checkNotNull(
            currency,
            r'UpdatePaymentRequest',
            'currency',
          ),
          exchangeRate: exchangeRate,
          paidOn: BuiltValueNullFieldError.checkNotNull(
            paidOn,
            r'UpdatePaymentRequest',
            'paidOn',
          ),
          note: note,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
