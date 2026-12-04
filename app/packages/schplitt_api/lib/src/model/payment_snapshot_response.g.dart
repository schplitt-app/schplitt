// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_snapshot_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class PaymentSnapshotResponseBuilder {
  void replace(PaymentSnapshotResponse other);
  void update(void Function(PaymentSnapshotResponseBuilder) updates);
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

  int? get baseAmount;
  set baseAmount(int? baseAmount);

  Date? get paidOn;
  set paidOn(Date? paidOn);

  String? get note;
  set note(String? note);
}

class _$$PaymentSnapshotResponse extends $PaymentSnapshotResponse {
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
  final int baseAmount;
  @override
  final Date paidOn;
  @override
  final String? note;

  factory _$$PaymentSnapshotResponse([
    void Function($PaymentSnapshotResponseBuilder)? updates,
  ]) => ($PaymentSnapshotResponseBuilder()..update(updates))._build();

  _$$PaymentSnapshotResponse._({
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
    required this.currency,
    this.exchangeRate,
    required this.baseAmount,
    required this.paidOn,
    this.note,
  }) : super._();
  @override
  $PaymentSnapshotResponse rebuild(
    void Function($PaymentSnapshotResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $PaymentSnapshotResponseBuilder toBuilder() =>
      $PaymentSnapshotResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $PaymentSnapshotResponse &&
        fromMemberId == other.fromMemberId &&
        toMemberId == other.toMemberId &&
        amount == other.amount &&
        currency == other.currency &&
        exchangeRate == other.exchangeRate &&
        baseAmount == other.baseAmount &&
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
    _$hash = $jc(_$hash, baseAmount.hashCode);
    _$hash = $jc(_$hash, paidOn.hashCode);
    _$hash = $jc(_$hash, note.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'$PaymentSnapshotResponse')
          ..add('fromMemberId', fromMemberId)
          ..add('toMemberId', toMemberId)
          ..add('amount', amount)
          ..add('currency', currency)
          ..add('exchangeRate', exchangeRate)
          ..add('baseAmount', baseAmount)
          ..add('paidOn', paidOn)
          ..add('note', note))
        .toString();
  }
}

class $PaymentSnapshotResponseBuilder
    implements
        Builder<$PaymentSnapshotResponse, $PaymentSnapshotResponseBuilder>,
        PaymentSnapshotResponseBuilder {
  _$$PaymentSnapshotResponse? _$v;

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

  int? _baseAmount;
  int? get baseAmount => _$this._baseAmount;
  set baseAmount(covariant int? baseAmount) => _$this._baseAmount = baseAmount;

  Date? _paidOn;
  Date? get paidOn => _$this._paidOn;
  set paidOn(covariant Date? paidOn) => _$this._paidOn = paidOn;

  String? _note;
  String? get note => _$this._note;
  set note(covariant String? note) => _$this._note = note;

  $PaymentSnapshotResponseBuilder() {
    $PaymentSnapshotResponse._defaults(this);
  }

  $PaymentSnapshotResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _fromMemberId = $v.fromMemberId;
      _toMemberId = $v.toMemberId;
      _amount = $v.amount;
      _currency = $v.currency;
      _exchangeRate = $v.exchangeRate;
      _baseAmount = $v.baseAmount;
      _paidOn = $v.paidOn;
      _note = $v.note;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant $PaymentSnapshotResponse other) {
    _$v = other as _$$PaymentSnapshotResponse;
  }

  @override
  void update(void Function($PaymentSnapshotResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $PaymentSnapshotResponse build() => _build();

  _$$PaymentSnapshotResponse _build() {
    final _$result =
        _$v ??
        _$$PaymentSnapshotResponse._(
          fromMemberId: BuiltValueNullFieldError.checkNotNull(
            fromMemberId,
            r'$PaymentSnapshotResponse',
            'fromMemberId',
          ),
          toMemberId: BuiltValueNullFieldError.checkNotNull(
            toMemberId,
            r'$PaymentSnapshotResponse',
            'toMemberId',
          ),
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'$PaymentSnapshotResponse',
            'amount',
          ),
          currency: BuiltValueNullFieldError.checkNotNull(
            currency,
            r'$PaymentSnapshotResponse',
            'currency',
          ),
          exchangeRate: exchangeRate,
          baseAmount: BuiltValueNullFieldError.checkNotNull(
            baseAmount,
            r'$PaymentSnapshotResponse',
            'baseAmount',
          ),
          paidOn: BuiltValueNullFieldError.checkNotNull(
            paidOn,
            r'$PaymentSnapshotResponse',
            'paidOn',
          ),
          note: note,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
