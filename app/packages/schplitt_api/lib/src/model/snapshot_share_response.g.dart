// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'snapshot_share_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SnapshotShareResponse extends SnapshotShareResponse {
  @override
  final String memberId;
  @override
  final int amount;
  @override
  final int? value;

  factory _$SnapshotShareResponse([
    void Function(SnapshotShareResponseBuilder)? updates,
  ]) => (SnapshotShareResponseBuilder()..update(updates))._build();

  _$SnapshotShareResponse._({
    required this.memberId,
    required this.amount,
    this.value,
  }) : super._();
  @override
  SnapshotShareResponse rebuild(
    void Function(SnapshotShareResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  SnapshotShareResponseBuilder toBuilder() =>
      SnapshotShareResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SnapshotShareResponse &&
        memberId == other.memberId &&
        amount == other.amount &&
        value == other.value;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, memberId.hashCode);
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jc(_$hash, value.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SnapshotShareResponse')
          ..add('memberId', memberId)
          ..add('amount', amount)
          ..add('value', value))
        .toString();
  }
}

class SnapshotShareResponseBuilder
    implements Builder<SnapshotShareResponse, SnapshotShareResponseBuilder> {
  _$SnapshotShareResponse? _$v;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(String? memberId) => _$this._memberId = memberId;

  int? _amount;
  int? get amount => _$this._amount;
  set amount(int? amount) => _$this._amount = amount;

  int? _value;
  int? get value => _$this._value;
  set value(int? value) => _$this._value = value;

  SnapshotShareResponseBuilder() {
    SnapshotShareResponse._defaults(this);
  }

  SnapshotShareResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _memberId = $v.memberId;
      _amount = $v.amount;
      _value = $v.value;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SnapshotShareResponse other) {
    _$v = other as _$SnapshotShareResponse;
  }

  @override
  void update(void Function(SnapshotShareResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SnapshotShareResponse build() => _build();

  _$SnapshotShareResponse _build() {
    final _$result =
        _$v ??
        _$SnapshotShareResponse._(
          memberId: BuiltValueNullFieldError.checkNotNull(
            memberId,
            r'SnapshotShareResponse',
            'memberId',
          ),
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'SnapshotShareResponse',
            'amount',
          ),
          value: value,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
