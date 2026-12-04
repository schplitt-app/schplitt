// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payer_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$PayerResponse extends PayerResponse {
  @override
  final String memberId;
  @override
  final int amount;
  @override
  final int baseAmount;

  factory _$PayerResponse([void Function(PayerResponseBuilder)? updates]) =>
      (PayerResponseBuilder()..update(updates))._build();

  _$PayerResponse._({
    required this.memberId,
    required this.amount,
    required this.baseAmount,
  }) : super._();
  @override
  PayerResponse rebuild(void Function(PayerResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  PayerResponseBuilder toBuilder() => PayerResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is PayerResponse &&
        memberId == other.memberId &&
        amount == other.amount &&
        baseAmount == other.baseAmount;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, memberId.hashCode);
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jc(_$hash, baseAmount.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'PayerResponse')
          ..add('memberId', memberId)
          ..add('amount', amount)
          ..add('baseAmount', baseAmount))
        .toString();
  }
}

class PayerResponseBuilder
    implements Builder<PayerResponse, PayerResponseBuilder> {
  _$PayerResponse? _$v;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(String? memberId) => _$this._memberId = memberId;

  int? _amount;
  int? get amount => _$this._amount;
  set amount(int? amount) => _$this._amount = amount;

  int? _baseAmount;
  int? get baseAmount => _$this._baseAmount;
  set baseAmount(int? baseAmount) => _$this._baseAmount = baseAmount;

  PayerResponseBuilder() {
    PayerResponse._defaults(this);
  }

  PayerResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _memberId = $v.memberId;
      _amount = $v.amount;
      _baseAmount = $v.baseAmount;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(PayerResponse other) {
    _$v = other as _$PayerResponse;
  }

  @override
  void update(void Function(PayerResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  PayerResponse build() => _build();

  _$PayerResponse _build() {
    final _$result =
        _$v ??
        _$PayerResponse._(
          memberId: BuiltValueNullFieldError.checkNotNull(
            memberId,
            r'PayerResponse',
            'memberId',
          ),
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'PayerResponse',
            'amount',
          ),
          baseAmount: BuiltValueNullFieldError.checkNotNull(
            baseAmount,
            r'PayerResponse',
            'baseAmount',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
