// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'created_invite_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CreatedInviteResponse extends CreatedInviteResponse {
  @override
  final String token;
  @override
  final InviteResponse invite;

  factory _$CreatedInviteResponse([
    void Function(CreatedInviteResponseBuilder)? updates,
  ]) => (CreatedInviteResponseBuilder()..update(updates))._build();

  _$CreatedInviteResponse._({required this.token, required this.invite})
    : super._();
  @override
  CreatedInviteResponse rebuild(
    void Function(CreatedInviteResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  CreatedInviteResponseBuilder toBuilder() =>
      CreatedInviteResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CreatedInviteResponse &&
        token == other.token &&
        invite == other.invite;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, token.hashCode);
    _$hash = $jc(_$hash, invite.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CreatedInviteResponse')
          ..add('token', token)
          ..add('invite', invite))
        .toString();
  }
}

class CreatedInviteResponseBuilder
    implements Builder<CreatedInviteResponse, CreatedInviteResponseBuilder> {
  _$CreatedInviteResponse? _$v;

  String? _token;
  String? get token => _$this._token;
  set token(String? token) => _$this._token = token;

  InviteResponseBuilder? _invite;
  InviteResponseBuilder get invite =>
      _$this._invite ??= InviteResponseBuilder();
  set invite(InviteResponseBuilder? invite) => _$this._invite = invite;

  CreatedInviteResponseBuilder() {
    CreatedInviteResponse._defaults(this);
  }

  CreatedInviteResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _token = $v.token;
      _invite = $v.invite.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CreatedInviteResponse other) {
    _$v = other as _$CreatedInviteResponse;
  }

  @override
  void update(void Function(CreatedInviteResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CreatedInviteResponse build() => _build();

  _$CreatedInviteResponse _build() {
    _$CreatedInviteResponse _$result;
    try {
      _$result =
          _$v ??
          _$CreatedInviteResponse._(
            token: BuiltValueNullFieldError.checkNotNull(
              token,
              r'CreatedInviteResponse',
              'token',
            ),
            invite: invite.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'invite';
        invite.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'CreatedInviteResponse',
          _$failedField,
          e.toString(),
        );
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
