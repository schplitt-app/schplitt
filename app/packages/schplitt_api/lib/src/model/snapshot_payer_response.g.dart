// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'snapshot_payer_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SnapshotPayerResponse extends SnapshotPayerResponse {
  @override
  final String memberId;
  @override
  final int amount;

  factory _$SnapshotPayerResponse([
    void Function(SnapshotPayerResponseBuilder)? updates,
  ]) => (SnapshotPayerResponseBuilder()..update(updates))._build();

  _$SnapshotPayerResponse._({required this.memberId, required this.amount})
    : super._();
  @override
  SnapshotPayerResponse rebuild(
    void Function(SnapshotPayerResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  SnapshotPayerResponseBuilder toBuilder() =>
      SnapshotPayerResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SnapshotPayerResponse &&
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
    return (newBuiltValueToStringHelper(r'SnapshotPayerResponse')
          ..add('memberId', memberId)
          ..add('amount', amount))
        .toString();
  }
}

class SnapshotPayerResponseBuilder
    implements Builder<SnapshotPayerResponse, SnapshotPayerResponseBuilder> {
  _$SnapshotPayerResponse? _$v;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(String? memberId) => _$this._memberId = memberId;

  int? _amount;
  int? get amount => _$this._amount;
  set amount(int? amount) => _$this._amount = amount;

  SnapshotPayerResponseBuilder() {
    SnapshotPayerResponse._defaults(this);
  }

  SnapshotPayerResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _memberId = $v.memberId;
      _amount = $v.amount;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SnapshotPayerResponse other) {
    _$v = other as _$SnapshotPayerResponse;
  }

  @override
  void update(void Function(SnapshotPayerResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SnapshotPayerResponse build() => _build();

  _$SnapshotPayerResponse _build() {
    final _$result =
        _$v ??
        _$SnapshotPayerResponse._(
          memberId: BuiltValueNullFieldError.checkNotNull(
            memberId,
            r'SnapshotPayerResponse',
            'memberId',
          ),
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'SnapshotPayerResponse',
            'amount',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
