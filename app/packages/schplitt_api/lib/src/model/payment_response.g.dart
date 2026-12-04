// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class PaymentResponseBuilder {
  void replace(PaymentResponse other);
  void update(void Function(PaymentResponseBuilder) updates);
  String? get id;
  set id(String? id);

  String? get fromMemberId;
  set fromMemberId(String? fromMemberId);

  String? get toMemberId;
  set toMemberId(String? toMemberId);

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

  Date? get paidOn;
  set paidOn(Date? paidOn);

  String? get note;
  set note(String? note);

  String? get createdBy;
  set createdBy(String? createdBy);

  int? get version;
  set version(int? version);
}

class _$$PaymentResponse extends $PaymentResponse {
  @override
  final String id;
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
  final ExchangeRateSource? rateSource;
  @override
  final int baseAmount;
  @override
  final Date paidOn;
  @override
  final String? note;
  @override
  final String? createdBy;
  @override
  final int version;

  factory _$$PaymentResponse([
    void Function($PaymentResponseBuilder)? updates,
  ]) => ($PaymentResponseBuilder()..update(updates))._build();

  _$$PaymentResponse._({
    required this.id,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
    required this.currency,
    this.exchangeRate,
    this.rateSource,
    required this.baseAmount,
    required this.paidOn,
    this.note,
    this.createdBy,
    required this.version,
  }) : super._();
  @override
  $PaymentResponse rebuild(void Function($PaymentResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  $PaymentResponseBuilder toBuilder() =>
      $PaymentResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $PaymentResponse &&
        id == other.id &&
        fromMemberId == other.fromMemberId &&
        toMemberId == other.toMemberId &&
        amount == other.amount &&
        currency == other.currency &&
        exchangeRate == other.exchangeRate &&
        rateSource == other.rateSource &&
        baseAmount == other.baseAmount &&
        paidOn == other.paidOn &&
        note == other.note &&
        createdBy == other.createdBy &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, fromMemberId.hashCode);
    _$hash = $jc(_$hash, toMemberId.hashCode);
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jc(_$hash, currency.hashCode);
    _$hash = $jc(_$hash, exchangeRate.hashCode);
    _$hash = $jc(_$hash, rateSource.hashCode);
    _$hash = $jc(_$hash, baseAmount.hashCode);
    _$hash = $jc(_$hash, paidOn.hashCode);
    _$hash = $jc(_$hash, note.hashCode);
    _$hash = $jc(_$hash, createdBy.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'$PaymentResponse')
          ..add('id', id)
          ..add('fromMemberId', fromMemberId)
          ..add('toMemberId', toMemberId)
          ..add('amount', amount)
          ..add('currency', currency)
          ..add('exchangeRate', exchangeRate)
          ..add('rateSource', rateSource)
          ..add('baseAmount', baseAmount)
          ..add('paidOn', paidOn)
          ..add('note', note)
          ..add('createdBy', createdBy)
          ..add('version', version))
        .toString();
  }
}

class $PaymentResponseBuilder
    implements
        Builder<$PaymentResponse, $PaymentResponseBuilder>,
        PaymentResponseBuilder {
  _$$PaymentResponse? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

  String? _fromMemberId;
  String? get fromMemberId => _$this._fromMemberId;
  set fromMemberId(covariant String? fromMemberId) =>
      _$this._fromMemberId = fromMemberId;

  String? _toMemberId;
  String? get toMemberId => _$this._toMemberId;
  set toMemberId(covariant String? toMemberId) =>
      _$this._toMemberId = toMemberId;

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

  Date? _paidOn;
  Date? get paidOn => _$this._paidOn;
  set paidOn(covariant Date? paidOn) => _$this._paidOn = paidOn;

  String? _note;
  String? get note => _$this._note;
  set note(covariant String? note) => _$this._note = note;

  String? _createdBy;
  String? get createdBy => _$this._createdBy;
  set createdBy(covariant String? createdBy) => _$this._createdBy = createdBy;

  int? _version;
  int? get version => _$this._version;
  set version(covariant int? version) => _$this._version = version;

  $PaymentResponseBuilder() {
    $PaymentResponse._defaults(this);
  }

  $PaymentResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _fromMemberId = $v.fromMemberId;
      _toMemberId = $v.toMemberId;
      _amount = $v.amount;
      _currency = $v.currency;
      _exchangeRate = $v.exchangeRate;
      _rateSource = $v.rateSource;
      _baseAmount = $v.baseAmount;
      _paidOn = $v.paidOn;
      _note = $v.note;
      _createdBy = $v.createdBy;
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant $PaymentResponse other) {
    _$v = other as _$$PaymentResponse;
  }

  @override
  void update(void Function($PaymentResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $PaymentResponse build() => _build();

  _$$PaymentResponse _build() {
    final _$result =
        _$v ??
        _$$PaymentResponse._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'$PaymentResponse',
            'id',
          ),
          fromMemberId: BuiltValueNullFieldError.checkNotNull(
            fromMemberId,
            r'$PaymentResponse',
            'fromMemberId',
          ),
          toMemberId: BuiltValueNullFieldError.checkNotNull(
            toMemberId,
            r'$PaymentResponse',
            'toMemberId',
          ),
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'$PaymentResponse',
            'amount',
          ),
          currency: BuiltValueNullFieldError.checkNotNull(
            currency,
            r'$PaymentResponse',
            'currency',
          ),
          exchangeRate: exchangeRate,
          rateSource: rateSource,
          baseAmount: BuiltValueNullFieldError.checkNotNull(
            baseAmount,
            r'$PaymentResponse',
            'baseAmount',
          ),
          paidOn: BuiltValueNullFieldError.checkNotNull(
            paidOn,
            r'$PaymentResponse',
            'paidOn',
          ),
          note: note,
          createdBy: createdBy,
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'$PaymentResponse',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
