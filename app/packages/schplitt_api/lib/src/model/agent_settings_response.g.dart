// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'agent_settings_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AgentSettingsResponse extends AgentSettingsResponse {
  @override
  final AgentAccessDto access;
  @override
  final BuiltList<AgentAppResponse> apps;
  @override
  final BuiltList<AgentKeyResponse> keys;
  @override
  final int maxClients;

  factory _$AgentSettingsResponse([
    void Function(AgentSettingsResponseBuilder)? updates,
  ]) => (AgentSettingsResponseBuilder()..update(updates))._build();

  _$AgentSettingsResponse._({
    required this.access,
    required this.apps,
    required this.keys,
    required this.maxClients,
  }) : super._();
  @override
  AgentSettingsResponse rebuild(
    void Function(AgentSettingsResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  AgentSettingsResponseBuilder toBuilder() =>
      AgentSettingsResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AgentSettingsResponse &&
        access == other.access &&
        apps == other.apps &&
        keys == other.keys &&
        maxClients == other.maxClients;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, access.hashCode);
    _$hash = $jc(_$hash, apps.hashCode);
    _$hash = $jc(_$hash, keys.hashCode);
    _$hash = $jc(_$hash, maxClients.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AgentSettingsResponse')
          ..add('access', access)
          ..add('apps', apps)
          ..add('keys', keys)
          ..add('maxClients', maxClients))
        .toString();
  }
}

class AgentSettingsResponseBuilder
    implements Builder<AgentSettingsResponse, AgentSettingsResponseBuilder> {
  _$AgentSettingsResponse? _$v;

  AgentAccessDto? _access;
  AgentAccessDto? get access => _$this._access;
  set access(AgentAccessDto? access) => _$this._access = access;

  ListBuilder<AgentAppResponse>? _apps;
  ListBuilder<AgentAppResponse> get apps =>
      _$this._apps ??= ListBuilder<AgentAppResponse>();
  set apps(ListBuilder<AgentAppResponse>? apps) => _$this._apps = apps;

  ListBuilder<AgentKeyResponse>? _keys;
  ListBuilder<AgentKeyResponse> get keys =>
      _$this._keys ??= ListBuilder<AgentKeyResponse>();
  set keys(ListBuilder<AgentKeyResponse>? keys) => _$this._keys = keys;

  int? _maxClients;
  int? get maxClients => _$this._maxClients;
  set maxClients(int? maxClients) => _$this._maxClients = maxClients;

  AgentSettingsResponseBuilder() {
    AgentSettingsResponse._defaults(this);
  }

  AgentSettingsResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _access = $v.access;
      _apps = $v.apps.toBuilder();
      _keys = $v.keys.toBuilder();
      _maxClients = $v.maxClients;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AgentSettingsResponse other) {
    _$v = other as _$AgentSettingsResponse;
  }

  @override
  void update(void Function(AgentSettingsResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AgentSettingsResponse build() => _build();

  _$AgentSettingsResponse _build() {
    _$AgentSettingsResponse _$result;
    try {
      _$result =
          _$v ??
          _$AgentSettingsResponse._(
            access: BuiltValueNullFieldError.checkNotNull(
              access,
              r'AgentSettingsResponse',
              'access',
            ),
            apps: apps.build(),
            keys: keys.build(),
            maxClients: BuiltValueNullFieldError.checkNotNull(
              maxClients,
              r'AgentSettingsResponse',
              'maxClients',
            ),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'apps';
        apps.build();
        _$failedField = 'keys';
        keys.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'AgentSettingsResponse',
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
