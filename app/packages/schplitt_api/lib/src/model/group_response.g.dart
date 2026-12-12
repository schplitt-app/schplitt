// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'group_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$GroupResponse extends GroupResponse {
  @override
  final String id;
  @override
  final String name;
  @override
  final String baseCurrency;
  @override
  final Permissions permissions;
  @override
  final bool? aiAgentsAllowed;
  @override
  final int version;
  @override
  final String me;
  @override
  final BuiltList<MemberResponse> members;

  factory _$GroupResponse([void Function(GroupResponseBuilder)? updates]) =>
      (GroupResponseBuilder()..update(updates))._build();

  _$GroupResponse._({
    required this.id,
    required this.name,
    required this.baseCurrency,
    required this.permissions,
    this.aiAgentsAllowed,
    required this.version,
    required this.me,
    required this.members,
  }) : super._();
  @override
  GroupResponse rebuild(void Function(GroupResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  GroupResponseBuilder toBuilder() => GroupResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is GroupResponse &&
        id == other.id &&
        name == other.name &&
        baseCurrency == other.baseCurrency &&
        permissions == other.permissions &&
        aiAgentsAllowed == other.aiAgentsAllowed &&
        version == other.version &&
        me == other.me &&
        members == other.members;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, baseCurrency.hashCode);
    _$hash = $jc(_$hash, permissions.hashCode);
    _$hash = $jc(_$hash, aiAgentsAllowed.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jc(_$hash, me.hashCode);
    _$hash = $jc(_$hash, members.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'GroupResponse')
          ..add('id', id)
          ..add('name', name)
          ..add('baseCurrency', baseCurrency)
          ..add('permissions', permissions)
          ..add('aiAgentsAllowed', aiAgentsAllowed)
          ..add('version', version)
          ..add('me', me)
          ..add('members', members))
        .toString();
  }
}

class GroupResponseBuilder
    implements Builder<GroupResponse, GroupResponseBuilder> {
  _$GroupResponse? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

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

  int? _version;
  int? get version => _$this._version;
  set version(int? version) => _$this._version = version;

  String? _me;
  String? get me => _$this._me;
  set me(String? me) => _$this._me = me;

  ListBuilder<MemberResponse>? _members;
  ListBuilder<MemberResponse> get members =>
      _$this._members ??= ListBuilder<MemberResponse>();
  set members(ListBuilder<MemberResponse>? members) =>
      _$this._members = members;

  GroupResponseBuilder() {
    GroupResponse._defaults(this);
  }

  GroupResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _name = $v.name;
      _baseCurrency = $v.baseCurrency;
      _permissions = $v.permissions.toBuilder();
      _aiAgentsAllowed = $v.aiAgentsAllowed;
      _version = $v.version;
      _me = $v.me;
      _members = $v.members.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(GroupResponse other) {
    _$v = other as _$GroupResponse;
  }

  @override
  void update(void Function(GroupResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  GroupResponse build() => _build();

  _$GroupResponse _build() {
    _$GroupResponse _$result;
    try {
      _$result =
          _$v ??
          _$GroupResponse._(
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'GroupResponse',
              'id',
            ),
            name: BuiltValueNullFieldError.checkNotNull(
              name,
              r'GroupResponse',
              'name',
            ),
            baseCurrency: BuiltValueNullFieldError.checkNotNull(
              baseCurrency,
              r'GroupResponse',
              'baseCurrency',
            ),
            permissions: permissions.build(),
            aiAgentsAllowed: aiAgentsAllowed,
            version: BuiltValueNullFieldError.checkNotNull(
              version,
              r'GroupResponse',
              'version',
            ),
            me: BuiltValueNullFieldError.checkNotNull(
              me,
              r'GroupResponse',
              'me',
            ),
            members: members.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'permissions';
        permissions.build();

        _$failedField = 'members';
        members.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'GroupResponse',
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
