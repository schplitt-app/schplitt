// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'permissions.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$Permissions extends Permissions {
  @override
  final bool membersCanInvite;
  @override
  final bool membersCanManageMembers;
  @override
  final bool membersCanEditAllEntries;

  factory _$Permissions([void Function(PermissionsBuilder)? updates]) =>
      (PermissionsBuilder()..update(updates))._build();

  _$Permissions._({
    required this.membersCanInvite,
    required this.membersCanManageMembers,
    required this.membersCanEditAllEntries,
  }) : super._();
  @override
  Permissions rebuild(void Function(PermissionsBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  PermissionsBuilder toBuilder() => PermissionsBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is Permissions &&
        membersCanInvite == other.membersCanInvite &&
        membersCanManageMembers == other.membersCanManageMembers &&
        membersCanEditAllEntries == other.membersCanEditAllEntries;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, membersCanInvite.hashCode);
    _$hash = $jc(_$hash, membersCanManageMembers.hashCode);
    _$hash = $jc(_$hash, membersCanEditAllEntries.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'Permissions')
          ..add('membersCanInvite', membersCanInvite)
          ..add('membersCanManageMembers', membersCanManageMembers)
          ..add('membersCanEditAllEntries', membersCanEditAllEntries))
        .toString();
  }
}

class PermissionsBuilder implements Builder<Permissions, PermissionsBuilder> {
  _$Permissions? _$v;

  bool? _membersCanInvite;
  bool? get membersCanInvite => _$this._membersCanInvite;
  set membersCanInvite(bool? membersCanInvite) =>
      _$this._membersCanInvite = membersCanInvite;

  bool? _membersCanManageMembers;
  bool? get membersCanManageMembers => _$this._membersCanManageMembers;
  set membersCanManageMembers(bool? membersCanManageMembers) =>
      _$this._membersCanManageMembers = membersCanManageMembers;

  bool? _membersCanEditAllEntries;
  bool? get membersCanEditAllEntries => _$this._membersCanEditAllEntries;
  set membersCanEditAllEntries(bool? membersCanEditAllEntries) =>
      _$this._membersCanEditAllEntries = membersCanEditAllEntries;

  PermissionsBuilder() {
    Permissions._defaults(this);
  }

  PermissionsBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _membersCanInvite = $v.membersCanInvite;
      _membersCanManageMembers = $v.membersCanManageMembers;
      _membersCanEditAllEntries = $v.membersCanEditAllEntries;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(Permissions other) {
    _$v = other as _$Permissions;
  }

  @override
  void update(void Function(PermissionsBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  Permissions build() => _build();

  _$Permissions _build() {
    final _$result =
        _$v ??
        _$Permissions._(
          membersCanInvite: BuiltValueNullFieldError.checkNotNull(
            membersCanInvite,
            r'Permissions',
            'membersCanInvite',
          ),
          membersCanManageMembers: BuiltValueNullFieldError.checkNotNull(
            membersCanManageMembers,
            r'Permissions',
            'membersCanManageMembers',
          ),
          membersCanEditAllEntries: BuiltValueNullFieldError.checkNotNull(
            membersCanEditAllEntries,
            r'Permissions',
            'membersCanEditAllEntries',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
