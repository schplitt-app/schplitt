// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_sum_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$MemberSumResponse extends MemberSumResponse {
  @override
  final String memberId;
  @override
  final int paid;
  @override
  final int share;

  factory _$MemberSumResponse([
    void Function(MemberSumResponseBuilder)? updates,
  ]) => (MemberSumResponseBuilder()..update(updates))._build();

  _$MemberSumResponse._({
    required this.memberId,
    required this.paid,
    required this.share,
  }) : super._();
  @override
  MemberSumResponse rebuild(void Function(MemberSumResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  MemberSumResponseBuilder toBuilder() =>
      MemberSumResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MemberSumResponse &&
        memberId == other.memberId &&
        paid == other.paid &&
        share == other.share;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, memberId.hashCode);
    _$hash = $jc(_$hash, paid.hashCode);
    _$hash = $jc(_$hash, share.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'MemberSumResponse')
          ..add('memberId', memberId)
          ..add('paid', paid)
          ..add('share', share))
        .toString();
  }
}

class MemberSumResponseBuilder
    implements Builder<MemberSumResponse, MemberSumResponseBuilder> {
  _$MemberSumResponse? _$v;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(String? memberId) => _$this._memberId = memberId;

  int? _paid;
  int? get paid => _$this._paid;
  set paid(int? paid) => _$this._paid = paid;

  int? _share;
  int? get share => _$this._share;
  set share(int? share) => _$this._share = share;

  MemberSumResponseBuilder() {
    MemberSumResponse._defaults(this);
  }

  MemberSumResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _memberId = $v.memberId;
      _paid = $v.paid;
      _share = $v.share;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(MemberSumResponse other) {
    _$v = other as _$MemberSumResponse;
  }

  @override
  void update(void Function(MemberSumResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MemberSumResponse build() => _build();

  _$MemberSumResponse _build() {
    final _$result =
        _$v ??
        _$MemberSumResponse._(
          memberId: BuiltValueNullFieldError.checkNotNull(
            memberId,
            r'MemberSumResponse',
            'memberId',
          ),
          paid: BuiltValueNullFieldError.checkNotNull(
            paid,
            r'MemberSumResponse',
            'paid',
          ),
          share: BuiltValueNullFieldError.checkNotNull(
            share,
            r'MemberSumResponse',
            'share',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
