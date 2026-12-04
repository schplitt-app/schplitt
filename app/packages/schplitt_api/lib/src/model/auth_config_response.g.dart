// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_config_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AuthConfigResponse extends AuthConfigResponse {
  @override
  final String issuer;
  @override
  final String clientId;
  @override
  final BuiltList<String> scopes;
  @override
  final bool resourceIndicator;

  factory _$AuthConfigResponse([
    void Function(AuthConfigResponseBuilder)? updates,
  ]) => (AuthConfigResponseBuilder()..update(updates))._build();

  _$AuthConfigResponse._({
    required this.issuer,
    required this.clientId,
    required this.scopes,
    required this.resourceIndicator,
  }) : super._();
  @override
  AuthConfigResponse rebuild(
    void Function(AuthConfigResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  AuthConfigResponseBuilder toBuilder() =>
      AuthConfigResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AuthConfigResponse &&
        issuer == other.issuer &&
        clientId == other.clientId &&
        scopes == other.scopes &&
        resourceIndicator == other.resourceIndicator;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, issuer.hashCode);
    _$hash = $jc(_$hash, clientId.hashCode);
    _$hash = $jc(_$hash, scopes.hashCode);
    _$hash = $jc(_$hash, resourceIndicator.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AuthConfigResponse')
          ..add('issuer', issuer)
          ..add('clientId', clientId)
          ..add('scopes', scopes)
          ..add('resourceIndicator', resourceIndicator))
        .toString();
  }
}

class AuthConfigResponseBuilder
    implements Builder<AuthConfigResponse, AuthConfigResponseBuilder> {
  _$AuthConfigResponse? _$v;

  String? _issuer;
  String? get issuer => _$this._issuer;
  set issuer(String? issuer) => _$this._issuer = issuer;

  String? _clientId;
  String? get clientId => _$this._clientId;
  set clientId(String? clientId) => _$this._clientId = clientId;

  ListBuilder<String>? _scopes;
  ListBuilder<String> get scopes => _$this._scopes ??= ListBuilder<String>();
  set scopes(ListBuilder<String>? scopes) => _$this._scopes = scopes;

  bool? _resourceIndicator;
  bool? get resourceIndicator => _$this._resourceIndicator;
  set resourceIndicator(bool? resourceIndicator) =>
      _$this._resourceIndicator = resourceIndicator;

  AuthConfigResponseBuilder() {
    AuthConfigResponse._defaults(this);
  }

  AuthConfigResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _issuer = $v.issuer;
      _clientId = $v.clientId;
      _scopes = $v.scopes.toBuilder();
      _resourceIndicator = $v.resourceIndicator;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AuthConfigResponse other) {
    _$v = other as _$AuthConfigResponse;
  }

  @override
  void update(void Function(AuthConfigResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AuthConfigResponse build() => _build();

  _$AuthConfigResponse _build() {
    _$AuthConfigResponse _$result;
    try {
      _$result =
          _$v ??
          _$AuthConfigResponse._(
            issuer: BuiltValueNullFieldError.checkNotNull(
              issuer,
              r'AuthConfigResponse',
              'issuer',
            ),
            clientId: BuiltValueNullFieldError.checkNotNull(
              clientId,
              r'AuthConfigResponse',
              'clientId',
            ),
            scopes: scopes.build(),
            resourceIndicator: BuiltValueNullFieldError.checkNotNull(
              resourceIndicator,
              r'AuthConfigResponse',
              'resourceIndicator',
            ),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'scopes';
        scopes.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'AuthConfigResponse',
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
