// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'share_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ShareResponse extends ShareResponse {
  @override
  final String memberId;
  @override
  final int? value;
  @override
  final int amount;
  @override
  final int baseAmount;

  factory _$ShareResponse([void Function(ShareResponseBuilder)? updates]) =>
      (ShareResponseBuilder()..update(updates))._build();

  _$ShareResponse._({
    required this.memberId,
    this.value,
    required this.amount,
    required this.baseAmount,
  }) : super._();
  @override
  ShareResponse rebuild(void Function(ShareResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ShareResponseBuilder toBuilder() => ShareResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ShareResponse &&
        memberId == other.memberId &&
        value == other.value &&
        amount == other.amount &&
        baseAmount == other.baseAmount;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, memberId.hashCode);
    _$hash = $jc(_$hash, value.hashCode);
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jc(_$hash, baseAmount.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ShareResponse')
          ..add('memberId', memberId)
          ..add('value', value)
          ..add('amount', amount)
          ..add('baseAmount', baseAmount))
        .toString();
  }
}

class ShareResponseBuilder
    implements Builder<ShareResponse, ShareResponseBuilder> {
  _$ShareResponse? _$v;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(String? memberId) => _$this._memberId = memberId;

  int? _value;
  int? get value => _$this._value;
  set value(int? value) => _$this._value = value;

  int? _amount;
  int? get amount => _$this._amount;
  set amount(int? amount) => _$this._amount = amount;

  int? _baseAmount;
  int? get baseAmount => _$this._baseAmount;
  set baseAmount(int? baseAmount) => _$this._baseAmount = baseAmount;

  ShareResponseBuilder() {
    ShareResponse._defaults(this);
  }

  ShareResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _memberId = $v.memberId;
      _value = $v.value;
      _amount = $v.amount;
      _baseAmount = $v.baseAmount;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ShareResponse other) {
    _$v = other as _$ShareResponse;
  }

  @override
  void update(void Function(ShareResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ShareResponse build() => _build();

  _$ShareResponse _build() {
    final _$result =
        _$v ??
        _$ShareResponse._(
          memberId: BuiltValueNullFieldError.checkNotNull(
            memberId,
            r'ShareResponse',
            'memberId',
          ),
          value: value,
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'ShareResponse',
            'amount',
          ),
          baseAmount: BuiltValueNullFieldError.checkNotNull(
            baseAmount,
            r'ShareResponse',
            'baseAmount',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
