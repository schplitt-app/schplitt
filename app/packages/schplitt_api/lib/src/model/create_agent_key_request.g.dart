// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_agent_key_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CreateAgentKeyRequest extends CreateAgentKeyRequest {
  @override
  final String name;
  @override
  final int? days;

  factory _$CreateAgentKeyRequest([
    void Function(CreateAgentKeyRequestBuilder)? updates,
  ]) => (CreateAgentKeyRequestBuilder()..update(updates))._build();

  _$CreateAgentKeyRequest._({required this.name, this.days}) : super._();
  @override
  CreateAgentKeyRequest rebuild(
    void Function(CreateAgentKeyRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  CreateAgentKeyRequestBuilder toBuilder() =>
      CreateAgentKeyRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CreateAgentKeyRequest &&
        name == other.name &&
        days == other.days;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, days.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CreateAgentKeyRequest')
          ..add('name', name)
          ..add('days', days))
        .toString();
  }
}

class CreateAgentKeyRequestBuilder
    implements Builder<CreateAgentKeyRequest, CreateAgentKeyRequestBuilder> {
  _$CreateAgentKeyRequest? _$v;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  int? _days;
  int? get days => _$this._days;
  set days(int? days) => _$this._days = days;

  CreateAgentKeyRequestBuilder() {
    CreateAgentKeyRequest._defaults(this);
  }

  CreateAgentKeyRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _name = $v.name;
      _days = $v.days;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CreateAgentKeyRequest other) {
    _$v = other as _$CreateAgentKeyRequest;
  }

  @override
  void update(void Function(CreateAgentKeyRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CreateAgentKeyRequest build() => _build();

  _$CreateAgentKeyRequest _build() {
    final _$result =
        _$v ??
        _$CreateAgentKeyRequest._(
          name: BuiltValueNullFieldError.checkNotNull(
            name,
            r'CreateAgentKeyRequest',
            'name',
          ),
          days: days,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
