// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'agent_key_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AgentKeyResponse extends AgentKeyResponse {
  @override
  final String id;
  @override
  final String name;
  @override
  final DateTime createdAt;
  @override
  final DateTime expiresAt;
  @override
  final DateTime? lastUsedAt;

  factory _$AgentKeyResponse([
    void Function(AgentKeyResponseBuilder)? updates,
  ]) => (AgentKeyResponseBuilder()..update(updates))._build();

  _$AgentKeyResponse._({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.expiresAt,
    this.lastUsedAt,
  }) : super._();
  @override
  AgentKeyResponse rebuild(void Function(AgentKeyResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AgentKeyResponseBuilder toBuilder() =>
      AgentKeyResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AgentKeyResponse &&
        id == other.id &&
        name == other.name &&
        createdAt == other.createdAt &&
        expiresAt == other.expiresAt &&
        lastUsedAt == other.lastUsedAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, createdAt.hashCode);
    _$hash = $jc(_$hash, expiresAt.hashCode);
    _$hash = $jc(_$hash, lastUsedAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AgentKeyResponse')
          ..add('id', id)
          ..add('name', name)
          ..add('createdAt', createdAt)
          ..add('expiresAt', expiresAt)
          ..add('lastUsedAt', lastUsedAt))
        .toString();
  }
}

class AgentKeyResponseBuilder
    implements Builder<AgentKeyResponse, AgentKeyResponseBuilder> {
  _$AgentKeyResponse? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  DateTime? _createdAt;
  DateTime? get createdAt => _$this._createdAt;
  set createdAt(DateTime? createdAt) => _$this._createdAt = createdAt;

  DateTime? _expiresAt;
  DateTime? get expiresAt => _$this._expiresAt;
  set expiresAt(DateTime? expiresAt) => _$this._expiresAt = expiresAt;

  DateTime? _lastUsedAt;
  DateTime? get lastUsedAt => _$this._lastUsedAt;
  set lastUsedAt(DateTime? lastUsedAt) => _$this._lastUsedAt = lastUsedAt;

  AgentKeyResponseBuilder() {
    AgentKeyResponse._defaults(this);
  }

  AgentKeyResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _name = $v.name;
      _createdAt = $v.createdAt;
      _expiresAt = $v.expiresAt;
      _lastUsedAt = $v.lastUsedAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AgentKeyResponse other) {
    _$v = other as _$AgentKeyResponse;
  }

  @override
  void update(void Function(AgentKeyResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AgentKeyResponse build() => _build();

  _$AgentKeyResponse _build() {
    final _$result =
        _$v ??
        _$AgentKeyResponse._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'AgentKeyResponse',
            'id',
          ),
          name: BuiltValueNullFieldError.checkNotNull(
            name,
            r'AgentKeyResponse',
            'name',
          ),
          createdAt: BuiltValueNullFieldError.checkNotNull(
            createdAt,
            r'AgentKeyResponse',
            'createdAt',
          ),
          expiresAt: BuiltValueNullFieldError.checkNotNull(
            expiresAt,
            r'AgentKeyResponse',
            'expiresAt',
          ),
          lastUsedAt: lastUsedAt,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
