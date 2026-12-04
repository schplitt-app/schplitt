// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payer_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$PayerRequest extends PayerRequest {
  @override
  final String memberId;
  @override
  final int amount;

  factory _$PayerRequest([void Function(PayerRequestBuilder)? updates]) =>
      (PayerRequestBuilder()..update(updates))._build();

  _$PayerRequest._({required this.memberId, required this.amount}) : super._();
  @override
  PayerRequest rebuild(void Function(PayerRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  PayerRequestBuilder toBuilder() => PayerRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is PayerRequest &&
        memberId == other.memberId &&
        amount == other.amount;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, memberId.hashCode);
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'PayerRequest')
          ..add('memberId', memberId)
          ..add('amount', amount))
        .toString();
  }
}

class PayerRequestBuilder
    implements Builder<PayerRequest, PayerRequestBuilder> {
  _$PayerRequest? _$v;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(String? memberId) => _$this._memberId = memberId;

  int? _amount;
  int? get amount => _$this._amount;
  set amount(int? amount) => _$this._amount = amount;

  PayerRequestBuilder() {
    PayerRequest._defaults(this);
  }

  PayerRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _memberId = $v.memberId;
      _amount = $v.amount;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(PayerRequest other) {
    _$v = other as _$PayerRequest;
  }

  @override
  void update(void Function(PayerRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  PayerRequest build() => _build();

  _$PayerRequest _build() {
    final _$result =
        _$v ??
        _$PayerRequest._(
          memberId: BuiltValueNullFieldError.checkNotNull(
            memberId,
            r'PayerRequest',
            'memberId',
          ),
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'PayerRequest',
            'amount',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
