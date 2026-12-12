// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_group_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$UpdateGroupRequest extends UpdateGroupRequest {
  @override
  final int version;
  @override
  final String? name;
  @override
  final String? baseCurrency;
  @override
  final Permissions? permissions;
  @override
  final bool? aiAgentsAllowed;

  factory _$UpdateGroupRequest([
    void Function(UpdateGroupRequestBuilder)? updates,
  ]) => (UpdateGroupRequestBuilder()..update(updates))._build();

  _$UpdateGroupRequest._({
    required this.version,
    this.name,
    this.baseCurrency,
    this.permissions,
    this.aiAgentsAllowed,
  }) : super._();
  @override
  UpdateGroupRequest rebuild(
    void Function(UpdateGroupRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  UpdateGroupRequestBuilder toBuilder() =>
      UpdateGroupRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is UpdateGroupRequest &&
        version == other.version &&
        name == other.name &&
        baseCurrency == other.baseCurrency &&
        permissions == other.permissions &&
        aiAgentsAllowed == other.aiAgentsAllowed;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, baseCurrency.hashCode);
    _$hash = $jc(_$hash, permissions.hashCode);
    _$hash = $jc(_$hash, aiAgentsAllowed.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'UpdateGroupRequest')
          ..add('version', version)
          ..add('name', name)
          ..add('baseCurrency', baseCurrency)
          ..add('permissions', permissions)
          ..add('aiAgentsAllowed', aiAgentsAllowed))
        .toString();
  }
}

class UpdateGroupRequestBuilder
    implements Builder<UpdateGroupRequest, UpdateGroupRequestBuilder> {
  _$UpdateGroupRequest? _$v;

  int? _version;
  int? get version => _$this._version;
  set version(int? version) => _$this._version = version;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  String? _baseCurrency;
  String? get baseCurrency => _$this._baseCurrency;
  set baseCurrency(String? baseCurrency) => _$this._baseCurrency = baseCurrency;

  PermissionsBuilder? _permissions;
  PermissionsBuilder get permissions =>
      _$this._permissions ??= PermissionsBuilder();
  set permissions(PermissionsBuilder? permissions) =>
      _$this._permissions = permissions;

  bool? _aiAgentsAllowed;
  bool? get aiAgentsAllowed => _$this._aiAgentsAllowed;
  set aiAgentsAllowed(bool? aiAgentsAllowed) =>
      _$this._aiAgentsAllowed = aiAgentsAllowed;

  UpdateGroupRequestBuilder() {
    UpdateGroupRequest._defaults(this);
  }

  UpdateGroupRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _version = $v.version;
      _name = $v.name;
      _baseCurrency = $v.baseCurrency;
      _permissions = $v.permissions?.toBuilder();
      _aiAgentsAllowed = $v.aiAgentsAllowed;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(UpdateGroupRequest other) {
    _$v = other as _$UpdateGroupRequest;
  }

  @override
  void update(void Function(UpdateGroupRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  UpdateGroupRequest build() => _build();

  _$UpdateGroupRequest _build() {
    _$UpdateGroupRequest _$result;
    try {
      _$result =
          _$v ??
          _$UpdateGroupRequest._(
            version: BuiltValueNullFieldError.checkNotNull(
              version,
              r'UpdateGroupRequest',
              'version',
            ),
            name: name,
            baseCurrency: baseCurrency,
            permissions: _permissions?.build(),
            aiAgentsAllowed: aiAgentsAllowed,
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'permissions';
        _permissions?.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'UpdateGroupRequest',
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
