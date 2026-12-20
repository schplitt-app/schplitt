// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sign_in_methods_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SignInMethodsResponse extends SignInMethodsResponse {
  @override
  final bool hasPassword;
  @override
  final BuiltList<TotpAppResponse> totpApps;

  factory _$SignInMethodsResponse([
    void Function(SignInMethodsResponseBuilder)? updates,
  ]) => (SignInMethodsResponseBuilder()..update(updates))._build();

  _$SignInMethodsResponse._({required this.hasPassword, required this.totpApps})
    : super._();
  @override
  SignInMethodsResponse rebuild(
    void Function(SignInMethodsResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  SignInMethodsResponseBuilder toBuilder() =>
      SignInMethodsResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SignInMethodsResponse &&
        hasPassword == other.hasPassword &&
        totpApps == other.totpApps;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, hasPassword.hashCode);
    _$hash = $jc(_$hash, totpApps.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SignInMethodsResponse')
          ..add('hasPassword', hasPassword)
          ..add('totpApps', totpApps))
        .toString();
  }
}

class SignInMethodsResponseBuilder
    implements Builder<SignInMethodsResponse, SignInMethodsResponseBuilder> {
  _$SignInMethodsResponse? _$v;

  bool? _hasPassword;
  bool? get hasPassword => _$this._hasPassword;
  set hasPassword(bool? hasPassword) => _$this._hasPassword = hasPassword;

  ListBuilder<TotpAppResponse>? _totpApps;
  ListBuilder<TotpAppResponse> get totpApps =>
      _$this._totpApps ??= ListBuilder<TotpAppResponse>();
  set totpApps(ListBuilder<TotpAppResponse>? totpApps) =>
      _$this._totpApps = totpApps;

  SignInMethodsResponseBuilder() {
    SignInMethodsResponse._defaults(this);
  }

  SignInMethodsResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _hasPassword = $v.hasPassword;
      _totpApps = $v.totpApps.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SignInMethodsResponse other) {
    _$v = other as _$SignInMethodsResponse;
  }

  @override
  void update(void Function(SignInMethodsResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SignInMethodsResponse build() => _build();

  _$SignInMethodsResponse _build() {
    _$SignInMethodsResponse _$result;
    try {
      _$result =
          _$v ??
          _$SignInMethodsResponse._(
            hasPassword: BuiltValueNullFieldError.checkNotNull(
              hasPassword,
              r'SignInMethodsResponse',
              'hasPassword',
            ),
            totpApps: totpApps.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'totpApps';
        totpApps.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'SignInMethodsResponse',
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
