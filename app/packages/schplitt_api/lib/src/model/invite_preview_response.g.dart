// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'invite_preview_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$InvitePreviewResponse extends InvitePreviewResponse {
  @override
  final String groupName;
  @override
  final int memberCount;
  @override
  final String invitedBy;
  @override
  final String? placeholderName;
  @override
  final DateTime expiresAt;

  factory _$InvitePreviewResponse([
    void Function(InvitePreviewResponseBuilder)? updates,
  ]) => (InvitePreviewResponseBuilder()..update(updates))._build();

  _$InvitePreviewResponse._({
    required this.groupName,
    required this.memberCount,
    required this.invitedBy,
    this.placeholderName,
    required this.expiresAt,
  }) : super._();
  @override
  InvitePreviewResponse rebuild(
    void Function(InvitePreviewResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  InvitePreviewResponseBuilder toBuilder() =>
      InvitePreviewResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is InvitePreviewResponse &&
        groupName == other.groupName &&
        memberCount == other.memberCount &&
        invitedBy == other.invitedBy &&
        placeholderName == other.placeholderName &&
        expiresAt == other.expiresAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, groupName.hashCode);
    _$hash = $jc(_$hash, memberCount.hashCode);
    _$hash = $jc(_$hash, invitedBy.hashCode);
    _$hash = $jc(_$hash, placeholderName.hashCode);
    _$hash = $jc(_$hash, expiresAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'InvitePreviewResponse')
          ..add('groupName', groupName)
          ..add('memberCount', memberCount)
          ..add('invitedBy', invitedBy)
          ..add('placeholderName', placeholderName)
          ..add('expiresAt', expiresAt))
        .toString();
  }
}

class InvitePreviewResponseBuilder
    implements Builder<InvitePreviewResponse, InvitePreviewResponseBuilder> {
  _$InvitePreviewResponse? _$v;

  String? _groupName;
  String? get groupName => _$this._groupName;
  set groupName(String? groupName) => _$this._groupName = groupName;

  int? _memberCount;
  int? get memberCount => _$this._memberCount;
  set memberCount(int? memberCount) => _$this._memberCount = memberCount;

  String? _invitedBy;
  String? get invitedBy => _$this._invitedBy;
  set invitedBy(String? invitedBy) => _$this._invitedBy = invitedBy;

  String? _placeholderName;
  String? get placeholderName => _$this._placeholderName;
  set placeholderName(String? placeholderName) =>
      _$this._placeholderName = placeholderName;

  DateTime? _expiresAt;
  DateTime? get expiresAt => _$this._expiresAt;
  set expiresAt(DateTime? expiresAt) => _$this._expiresAt = expiresAt;

  InvitePreviewResponseBuilder() {
    InvitePreviewResponse._defaults(this);
  }

  InvitePreviewResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _groupName = $v.groupName;
      _memberCount = $v.memberCount;
      _invitedBy = $v.invitedBy;
      _placeholderName = $v.placeholderName;
      _expiresAt = $v.expiresAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(InvitePreviewResponse other) {
    _$v = other as _$InvitePreviewResponse;
  }

  @override
  void update(void Function(InvitePreviewResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  InvitePreviewResponse build() => _build();

  _$InvitePreviewResponse _build() {
    final _$result =
        _$v ??
        _$InvitePreviewResponse._(
          groupName: BuiltValueNullFieldError.checkNotNull(
            groupName,
            r'InvitePreviewResponse',
            'groupName',
          ),
          memberCount: BuiltValueNullFieldError.checkNotNull(
            memberCount,
            r'InvitePreviewResponse',
            'memberCount',
          ),
          invitedBy: BuiltValueNullFieldError.checkNotNull(
            invitedBy,
            r'InvitePreviewResponse',
            'invitedBy',
          ),
          placeholderName: placeholderName,
          expiresAt: BuiltValueNullFieldError.checkNotNull(
            expiresAt,
            r'InvitePreviewResponse',
            'expiresAt',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
