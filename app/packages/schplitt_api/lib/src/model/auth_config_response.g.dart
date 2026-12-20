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
  @override
  final BuiltMap<String, String>? addPasskeyParameters;
  @override
  final BuiltMap<String, String>? changePasswordParameters;
  @override
  final BuiltMap<String, String>? changeEmailParameters;
  @override
  final BuiltMap<String, String>? addTotpParameters;
  @override
  final String? accountUrl;

  factory _$AuthConfigResponse([
    void Function(AuthConfigResponseBuilder)? updates,
  ]) => (AuthConfigResponseBuilder()..update(updates))._build();

  _$AuthConfigResponse._({
    required this.issuer,
    required this.clientId,
    required this.scopes,
    required this.resourceIndicator,
    this.addPasskeyParameters,
    this.changePasswordParameters,
    this.changeEmailParameters,
    this.addTotpParameters,
    this.accountUrl,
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
        resourceIndicator == other.resourceIndicator &&
        addPasskeyParameters == other.addPasskeyParameters &&
        changePasswordParameters == other.changePasswordParameters &&
        changeEmailParameters == other.changeEmailParameters &&
        addTotpParameters == other.addTotpParameters &&
        accountUrl == other.accountUrl;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, issuer.hashCode);
    _$hash = $jc(_$hash, clientId.hashCode);
    _$hash = $jc(_$hash, scopes.hashCode);
    _$hash = $jc(_$hash, resourceIndicator.hashCode);
    _$hash = $jc(_$hash, addPasskeyParameters.hashCode);
    _$hash = $jc(_$hash, changePasswordParameters.hashCode);
    _$hash = $jc(_$hash, changeEmailParameters.hashCode);
    _$hash = $jc(_$hash, addTotpParameters.hashCode);
    _$hash = $jc(_$hash, accountUrl.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AuthConfigResponse')
          ..add('issuer', issuer)
          ..add('clientId', clientId)
          ..add('scopes', scopes)
          ..add('resourceIndicator', resourceIndicator)
          ..add('addPasskeyParameters', addPasskeyParameters)
          ..add('changePasswordParameters', changePasswordParameters)
          ..add('changeEmailParameters', changeEmailParameters)
          ..add('addTotpParameters', addTotpParameters)
          ..add('accountUrl', accountUrl))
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

  MapBuilder<String, String>? _addPasskeyParameters;
  MapBuilder<String, String> get addPasskeyParameters =>
      _$this._addPasskeyParameters ??= MapBuilder<String, String>();
  set addPasskeyParameters(MapBuilder<String, String>? addPasskeyParameters) =>
      _$this._addPasskeyParameters = addPasskeyParameters;

  MapBuilder<String, String>? _changePasswordParameters;
  MapBuilder<String, String> get changePasswordParameters =>
      _$this._changePasswordParameters ??= MapBuilder<String, String>();
  set changePasswordParameters(
    MapBuilder<String, String>? changePasswordParameters,
  ) => _$this._changePasswordParameters = changePasswordParameters;

  MapBuilder<String, String>? _changeEmailParameters;
  MapBuilder<String, String> get changeEmailParameters =>
      _$this._changeEmailParameters ??= MapBuilder<String, String>();
  set changeEmailParameters(
    MapBuilder<String, String>? changeEmailParameters,
  ) => _$this._changeEmailParameters = changeEmailParameters;

  MapBuilder<String, String>? _addTotpParameters;
  MapBuilder<String, String> get addTotpParameters =>
      _$this._addTotpParameters ??= MapBuilder<String, String>();
  set addTotpParameters(MapBuilder<String, String>? addTotpParameters) =>
      _$this._addTotpParameters = addTotpParameters;

  String? _accountUrl;
  String? get accountUrl => _$this._accountUrl;
  set accountUrl(String? accountUrl) => _$this._accountUrl = accountUrl;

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
      _addPasskeyParameters = $v.addPasskeyParameters?.toBuilder();
      _changePasswordParameters = $v.changePasswordParameters?.toBuilder();
      _changeEmailParameters = $v.changeEmailParameters?.toBuilder();
      _addTotpParameters = $v.addTotpParameters?.toBuilder();
      _accountUrl = $v.accountUrl;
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
            addPasskeyParameters: _addPasskeyParameters?.build(),
            changePasswordParameters: _changePasswordParameters?.build(),
            changeEmailParameters: _changeEmailParameters?.build(),
            addTotpParameters: _addTotpParameters?.build(),
            accountUrl: accountUrl,
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'scopes';
        scopes.build();

        _$failedField = 'addPasskeyParameters';
        _addPasskeyParameters?.build();
        _$failedField = 'changePasswordParameters';
        _changePasswordParameters?.build();
        _$failedField = 'changeEmailParameters';
        _changeEmailParameters?.build();
        _$failedField = 'addTotpParameters';
        _addTotpParameters?.build();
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
