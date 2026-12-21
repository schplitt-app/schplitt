// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_group_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CreateGroupRequest extends CreateGroupRequest {
  @override
  final String? id;
  @override
  final String? memberId;
  @override
  final String name;
  @override
  final String baseCurrency;
  @override
  final Permissions? permissions;
  @override
  final AgentAccessDto? aiAccess;
  @override
  final BuiltList<NewCategoryRequest>? categories;

  factory _$CreateGroupRequest([
    void Function(CreateGroupRequestBuilder)? updates,
  ]) => (CreateGroupRequestBuilder()..update(updates))._build();

  _$CreateGroupRequest._({
    this.id,
    this.memberId,
    required this.name,
    required this.baseCurrency,
    this.permissions,
    this.aiAccess,
    this.categories,
  }) : super._();
  @override
  CreateGroupRequest rebuild(
    void Function(CreateGroupRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  CreateGroupRequestBuilder toBuilder() =>
      CreateGroupRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CreateGroupRequest &&
        id == other.id &&
        memberId == other.memberId &&
        name == other.name &&
        baseCurrency == other.baseCurrency &&
        permissions == other.permissions &&
        aiAccess == other.aiAccess &&
        categories == other.categories;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, memberId.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, baseCurrency.hashCode);
    _$hash = $jc(_$hash, permissions.hashCode);
    _$hash = $jc(_$hash, aiAccess.hashCode);
    _$hash = $jc(_$hash, categories.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CreateGroupRequest')
          ..add('id', id)
          ..add('memberId', memberId)
          ..add('name', name)
          ..add('baseCurrency', baseCurrency)
          ..add('permissions', permissions)
          ..add('aiAccess', aiAccess)
          ..add('categories', categories))
        .toString();
  }
}

class CreateGroupRequestBuilder
    implements Builder<CreateGroupRequest, CreateGroupRequestBuilder> {
  _$CreateGroupRequest? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(String? memberId) => _$this._memberId = memberId;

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

  AgentAccessDto? _aiAccess;
  AgentAccessDto? get aiAccess => _$this._aiAccess;
  set aiAccess(AgentAccessDto? aiAccess) => _$this._aiAccess = aiAccess;

  ListBuilder<NewCategoryRequest>? _categories;
  ListBuilder<NewCategoryRequest> get categories =>
      _$this._categories ??= ListBuilder<NewCategoryRequest>();
  set categories(ListBuilder<NewCategoryRequest>? categories) =>
      _$this._categories = categories;

  CreateGroupRequestBuilder() {
    CreateGroupRequest._defaults(this);
  }

  CreateGroupRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _memberId = $v.memberId;
      _name = $v.name;
      _baseCurrency = $v.baseCurrency;
      _permissions = $v.permissions?.toBuilder();
      _aiAccess = $v.aiAccess;
      _categories = $v.categories?.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CreateGroupRequest other) {
    _$v = other as _$CreateGroupRequest;
  }

  @override
  void update(void Function(CreateGroupRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CreateGroupRequest build() => _build();

  _$CreateGroupRequest _build() {
    _$CreateGroupRequest _$result;
    try {
      _$result =
          _$v ??
          _$CreateGroupRequest._(
            id: id,
            memberId: memberId,
            name: BuiltValueNullFieldError.checkNotNull(
              name,
              r'CreateGroupRequest',
              'name',
            ),
            baseCurrency: BuiltValueNullFieldError.checkNotNull(
              baseCurrency,
              r'CreateGroupRequest',
              'baseCurrency',
            ),
            permissions: _permissions?.build(),
            aiAccess: aiAccess,
            categories: _categories?.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'permissions';
        _permissions?.build();

        _$failedField = 'categories';
        _categories?.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'CreateGroupRequest',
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
