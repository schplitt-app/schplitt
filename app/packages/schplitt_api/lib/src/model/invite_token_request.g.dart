// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'invite_token_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$InviteTokenRequest extends InviteTokenRequest {
  @override
  final String token;

  factory _$InviteTokenRequest([
    void Function(InviteTokenRequestBuilder)? updates,
  ]) => (InviteTokenRequestBuilder()..update(updates))._build();

  _$InviteTokenRequest._({required this.token}) : super._();
  @override
  InviteTokenRequest rebuild(
    void Function(InviteTokenRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  InviteTokenRequestBuilder toBuilder() =>
      InviteTokenRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is InviteTokenRequest && token == other.token;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, token.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(
      r'InviteTokenRequest',
    )..add('token', token)).toString();
  }
}

class InviteTokenRequestBuilder
    implements Builder<InviteTokenRequest, InviteTokenRequestBuilder> {
  _$InviteTokenRequest? _$v;

  String? _token;
  String? get token => _$this._token;
  set token(String? token) => _$this._token = token;

  InviteTokenRequestBuilder() {
    InviteTokenRequest._defaults(this);
  }

  InviteTokenRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _token = $v.token;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(InviteTokenRequest other) {
    _$v = other as _$InviteTokenRequest;
  }

  @override
  void update(void Function(InviteTokenRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  InviteTokenRequest build() => _build();

  _$InviteTokenRequest _build() {
    final _$result =
        _$v ??
        _$InviteTokenRequest._(
          token: BuiltValueNullFieldError.checkNotNull(
            token,
            r'InviteTokenRequest',
            'token',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
