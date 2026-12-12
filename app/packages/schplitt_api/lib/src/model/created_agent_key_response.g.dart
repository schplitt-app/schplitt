// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'created_agent_key_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CreatedAgentKeyResponse extends CreatedAgentKeyResponse {
  @override
  final AgentKeyResponse key;
  @override
  final String token;

  factory _$CreatedAgentKeyResponse([
    void Function(CreatedAgentKeyResponseBuilder)? updates,
  ]) => (CreatedAgentKeyResponseBuilder()..update(updates))._build();

  _$CreatedAgentKeyResponse._({required this.key, required this.token})
    : super._();
  @override
  CreatedAgentKeyResponse rebuild(
    void Function(CreatedAgentKeyResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  CreatedAgentKeyResponseBuilder toBuilder() =>
      CreatedAgentKeyResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CreatedAgentKeyResponse &&
        key == other.key &&
        token == other.token;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, key.hashCode);
    _$hash = $jc(_$hash, token.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CreatedAgentKeyResponse')
          ..add('key', key)
          ..add('token', token))
        .toString();
  }
}

class CreatedAgentKeyResponseBuilder
    implements
        Builder<CreatedAgentKeyResponse, CreatedAgentKeyResponseBuilder> {
  _$CreatedAgentKeyResponse? _$v;

  AgentKeyResponseBuilder? _key;
  AgentKeyResponseBuilder get key => _$this._key ??= AgentKeyResponseBuilder();
  set key(AgentKeyResponseBuilder? key) => _$this._key = key;

  String? _token;
  String? get token => _$this._token;
  set token(String? token) => _$this._token = token;

  CreatedAgentKeyResponseBuilder() {
    CreatedAgentKeyResponse._defaults(this);
  }

  CreatedAgentKeyResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _key = $v.key.toBuilder();
      _token = $v.token;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CreatedAgentKeyResponse other) {
    _$v = other as _$CreatedAgentKeyResponse;
  }

  @override
  void update(void Function(CreatedAgentKeyResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CreatedAgentKeyResponse build() => _build();

  _$CreatedAgentKeyResponse _build() {
    _$CreatedAgentKeyResponse _$result;
    try {
      _$result =
          _$v ??
          _$CreatedAgentKeyResponse._(
            key: key.build(),
            token: BuiltValueNullFieldError.checkNotNull(
              token,
              r'CreatedAgentKeyResponse',
              'token',
            ),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'key';
        key.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'CreatedAgentKeyResponse',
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
