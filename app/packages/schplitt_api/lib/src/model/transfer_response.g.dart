// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transfer_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$TransferResponse extends TransferResponse {
  @override
  final String fromMemberId;
  @override
  final String toMemberId;
  @override
  final int amount;

  factory _$TransferResponse([
    void Function(TransferResponseBuilder)? updates,
  ]) => (TransferResponseBuilder()..update(updates))._build();

  _$TransferResponse._({
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
  }) : super._();
  @override
  TransferResponse rebuild(void Function(TransferResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  TransferResponseBuilder toBuilder() =>
      TransferResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is TransferResponse &&
        fromMemberId == other.fromMemberId &&
        toMemberId == other.toMemberId &&
        amount == other.amount;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, fromMemberId.hashCode);
    _$hash = $jc(_$hash, toMemberId.hashCode);
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'TransferResponse')
          ..add('fromMemberId', fromMemberId)
          ..add('toMemberId', toMemberId)
          ..add('amount', amount))
        .toString();
  }
}

class TransferResponseBuilder
    implements Builder<TransferResponse, TransferResponseBuilder> {
  _$TransferResponse? _$v;

  String? _fromMemberId;
  String? get fromMemberId => _$this._fromMemberId;
  set fromMemberId(String? fromMemberId) => _$this._fromMemberId = fromMemberId;

  String? _toMemberId;
  String? get toMemberId => _$this._toMemberId;
  set toMemberId(String? toMemberId) => _$this._toMemberId = toMemberId;

  int? _amount;
  int? get amount => _$this._amount;
  set amount(int? amount) => _$this._amount = amount;

  TransferResponseBuilder() {
    TransferResponse._defaults(this);
  }

  TransferResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _fromMemberId = $v.fromMemberId;
      _toMemberId = $v.toMemberId;
      _amount = $v.amount;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(TransferResponse other) {
    _$v = other as _$TransferResponse;
  }

  @override
  void update(void Function(TransferResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  TransferResponse build() => _build();

  _$TransferResponse _build() {
    final _$result =
        _$v ??
        _$TransferResponse._(
          fromMemberId: BuiltValueNullFieldError.checkNotNull(
            fromMemberId,
            r'TransferResponse',
            'fromMemberId',
          ),
          toMemberId: BuiltValueNullFieldError.checkNotNull(
            toMemberId,
            r'TransferResponse',
            'toMemberId',
          ),
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'TransferResponse',
            'amount',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
