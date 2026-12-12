// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'agent_app_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AgentAppResponse extends AgentAppResponse {
  @override
  final String id;
  @override
  final String name;
  @override
  final String? origin;
  @override
  final AgentAppStatusDto status;
  @override
  final DateTime createdAt;
  @override
  final DateTime? lastUsedAt;

  factory _$AgentAppResponse([
    void Function(AgentAppResponseBuilder)? updates,
  ]) => (AgentAppResponseBuilder()..update(updates))._build();

  _$AgentAppResponse._({
    required this.id,
    required this.name,
    this.origin,
    required this.status,
    required this.createdAt,
    this.lastUsedAt,
  }) : super._();
  @override
  AgentAppResponse rebuild(void Function(AgentAppResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AgentAppResponseBuilder toBuilder() =>
      AgentAppResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AgentAppResponse &&
        id == other.id &&
        name == other.name &&
        origin == other.origin &&
        status == other.status &&
        createdAt == other.createdAt &&
        lastUsedAt == other.lastUsedAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, origin.hashCode);
    _$hash = $jc(_$hash, status.hashCode);
    _$hash = $jc(_$hash, createdAt.hashCode);
    _$hash = $jc(_$hash, lastUsedAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AgentAppResponse')
          ..add('id', id)
          ..add('name', name)
          ..add('origin', origin)
          ..add('status', status)
          ..add('createdAt', createdAt)
          ..add('lastUsedAt', lastUsedAt))
        .toString();
  }
}

class AgentAppResponseBuilder
    implements Builder<AgentAppResponse, AgentAppResponseBuilder> {
  _$AgentAppResponse? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  String? _origin;
  String? get origin => _$this._origin;
  set origin(String? origin) => _$this._origin = origin;

  AgentAppStatusDto? _status;
  AgentAppStatusDto? get status => _$this._status;
  set status(AgentAppStatusDto? status) => _$this._status = status;

  DateTime? _createdAt;
  DateTime? get createdAt => _$this._createdAt;
  set createdAt(DateTime? createdAt) => _$this._createdAt = createdAt;

  DateTime? _lastUsedAt;
  DateTime? get lastUsedAt => _$this._lastUsedAt;
  set lastUsedAt(DateTime? lastUsedAt) => _$this._lastUsedAt = lastUsedAt;

  AgentAppResponseBuilder() {
    AgentAppResponse._defaults(this);
  }

  AgentAppResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _name = $v.name;
      _origin = $v.origin;
      _status = $v.status;
      _createdAt = $v.createdAt;
      _lastUsedAt = $v.lastUsedAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AgentAppResponse other) {
    _$v = other as _$AgentAppResponse;
  }

  @override
  void update(void Function(AgentAppResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AgentAppResponse build() => _build();

  _$AgentAppResponse _build() {
    final _$result =
        _$v ??
        _$AgentAppResponse._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'AgentAppResponse',
            'id',
          ),
          name: BuiltValueNullFieldError.checkNotNull(
            name,
            r'AgentAppResponse',
            'name',
          ),
          origin: origin,
          status: BuiltValueNullFieldError.checkNotNull(
            status,
            r'AgentAppResponse',
            'status',
          ),
          createdAt: BuiltValueNullFieldError.checkNotNull(
            createdAt,
            r'AgentAppResponse',
            'createdAt',
          ),
          lastUsedAt: lastUsedAt,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
