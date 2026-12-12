// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_agent_settings_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$UpdateAgentSettingsRequest extends UpdateAgentSettingsRequest {
  @override
  final AgentAccessDto access;

  factory _$UpdateAgentSettingsRequest([
    void Function(UpdateAgentSettingsRequestBuilder)? updates,
  ]) => (UpdateAgentSettingsRequestBuilder()..update(updates))._build();

  _$UpdateAgentSettingsRequest._({required this.access}) : super._();
  @override
  UpdateAgentSettingsRequest rebuild(
    void Function(UpdateAgentSettingsRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  UpdateAgentSettingsRequestBuilder toBuilder() =>
      UpdateAgentSettingsRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is UpdateAgentSettingsRequest && access == other.access;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, access.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(
      r'UpdateAgentSettingsRequest',
    )..add('access', access)).toString();
  }
}

class UpdateAgentSettingsRequestBuilder
    implements
        Builder<UpdateAgentSettingsRequest, UpdateAgentSettingsRequestBuilder> {
  _$UpdateAgentSettingsRequest? _$v;

  AgentAccessDto? _access;
  AgentAccessDto? get access => _$this._access;
  set access(AgentAccessDto? access) => _$this._access = access;

  UpdateAgentSettingsRequestBuilder() {
    UpdateAgentSettingsRequest._defaults(this);
  }

  UpdateAgentSettingsRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _access = $v.access;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(UpdateAgentSettingsRequest other) {
    _$v = other as _$UpdateAgentSettingsRequest;
  }

  @override
  void update(void Function(UpdateAgentSettingsRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  UpdateAgentSettingsRequest build() => _build();

  _$UpdateAgentSettingsRequest _build() {
    final _$result =
        _$v ??
        _$UpdateAgentSettingsRequest._(
          access: BuiltValueNullFieldError.checkNotNull(
            access,
            r'UpdateAgentSettingsRequest',
            'access',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
