// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'accept_invite_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AcceptInviteResponse extends AcceptInviteResponse {
  @override
  final String groupId;
  @override
  final String memberId;
  @override
  final bool joined;

  factory _$AcceptInviteResponse([
    void Function(AcceptInviteResponseBuilder)? updates,
  ]) => (AcceptInviteResponseBuilder()..update(updates))._build();

  _$AcceptInviteResponse._({
    required this.groupId,
    required this.memberId,
    required this.joined,
  }) : super._();
  @override
  AcceptInviteResponse rebuild(
    void Function(AcceptInviteResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  AcceptInviteResponseBuilder toBuilder() =>
      AcceptInviteResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AcceptInviteResponse &&
        groupId == other.groupId &&
        memberId == other.memberId &&
        joined == other.joined;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, memberId.hashCode);
    _$hash = $jc(_$hash, joined.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AcceptInviteResponse')
          ..add('groupId', groupId)
          ..add('memberId', memberId)
          ..add('joined', joined))
        .toString();
  }
}

class AcceptInviteResponseBuilder
    implements Builder<AcceptInviteResponse, AcceptInviteResponseBuilder> {
  _$AcceptInviteResponse? _$v;

  String? _groupId;
  String? get groupId => _$this._groupId;
  set groupId(String? groupId) => _$this._groupId = groupId;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(String? memberId) => _$this._memberId = memberId;

  bool? _joined;
  bool? get joined => _$this._joined;
  set joined(bool? joined) => _$this._joined = joined;

  AcceptInviteResponseBuilder() {
    AcceptInviteResponse._defaults(this);
  }

  AcceptInviteResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _groupId = $v.groupId;
      _memberId = $v.memberId;
      _joined = $v.joined;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AcceptInviteResponse other) {
    _$v = other as _$AcceptInviteResponse;
  }

  @override
  void update(void Function(AcceptInviteResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AcceptInviteResponse build() => _build();

  _$AcceptInviteResponse _build() {
    final _$result =
        _$v ??
        _$AcceptInviteResponse._(
          groupId: BuiltValueNullFieldError.checkNotNull(
            groupId,
            r'AcceptInviteResponse',
            'groupId',
          ),
          memberId: BuiltValueNullFieldError.checkNotNull(
            memberId,
            r'AcceptInviteResponse',
            'memberId',
          ),
          joined: BuiltValueNullFieldError.checkNotNull(
            joined,
            r'AcceptInviteResponse',
            'joined',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
