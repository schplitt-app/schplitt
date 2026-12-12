// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'group_snapshot_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class GroupSnapshotResponseBuilder {
  void replace(GroupSnapshotResponse other);
  void update(void Function(GroupSnapshotResponseBuilder) updates);
  String? get name;
  set name(String? name);

  String? get baseCurrency;
  set baseCurrency(String? baseCurrency);

  bool? get membersCanInvite;
  set membersCanInvite(bool? membersCanInvite);

  bool? get membersCanManageMembers;
  set membersCanManageMembers(bool? membersCanManageMembers);

  bool? get membersCanEditAllEntries;
  set membersCanEditAllEntries(bool? membersCanEditAllEntries);

  AgentAccessDto? get aiAccess;
  set aiAccess(AgentAccessDto? aiAccess);
}

class _$$GroupSnapshotResponse extends $GroupSnapshotResponse {
  @override
  final String name;
  @override
  final String baseCurrency;
  @override
  final bool membersCanInvite;
  @override
  final bool membersCanManageMembers;
  @override
  final bool membersCanEditAllEntries;
  @override
  final AgentAccessDto? aiAccess;

  factory _$$GroupSnapshotResponse([
    void Function($GroupSnapshotResponseBuilder)? updates,
  ]) => ($GroupSnapshotResponseBuilder()..update(updates))._build();

  _$$GroupSnapshotResponse._({
    required this.name,
    required this.baseCurrency,
    required this.membersCanInvite,
    required this.membersCanManageMembers,
    required this.membersCanEditAllEntries,
    this.aiAccess,
  }) : super._();
  @override
  $GroupSnapshotResponse rebuild(
    void Function($GroupSnapshotResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $GroupSnapshotResponseBuilder toBuilder() =>
      $GroupSnapshotResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $GroupSnapshotResponse &&
        name == other.name &&
        baseCurrency == other.baseCurrency &&
        membersCanInvite == other.membersCanInvite &&
        membersCanManageMembers == other.membersCanManageMembers &&
        membersCanEditAllEntries == other.membersCanEditAllEntries &&
        aiAccess == other.aiAccess;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, baseCurrency.hashCode);
    _$hash = $jc(_$hash, membersCanInvite.hashCode);
    _$hash = $jc(_$hash, membersCanManageMembers.hashCode);
    _$hash = $jc(_$hash, membersCanEditAllEntries.hashCode);
    _$hash = $jc(_$hash, aiAccess.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'$GroupSnapshotResponse')
          ..add('name', name)
          ..add('baseCurrency', baseCurrency)
          ..add('membersCanInvite', membersCanInvite)
          ..add('membersCanManageMembers', membersCanManageMembers)
          ..add('membersCanEditAllEntries', membersCanEditAllEntries)
          ..add('aiAccess', aiAccess))
        .toString();
  }
}

class $GroupSnapshotResponseBuilder
    implements
        Builder<$GroupSnapshotResponse, $GroupSnapshotResponseBuilder>,
        GroupSnapshotResponseBuilder {
  _$$GroupSnapshotResponse? _$v;

  String? _name;
  String? get name => _$this._name;
  set name(covariant String? name) => _$this._name = name;

  String? _baseCurrency;
  String? get baseCurrency => _$this._baseCurrency;
  set baseCurrency(covariant String? baseCurrency) =>
      _$this._baseCurrency = baseCurrency;

  bool? _membersCanInvite;
  bool? get membersCanInvite => _$this._membersCanInvite;
  set membersCanInvite(covariant bool? membersCanInvite) =>
      _$this._membersCanInvite = membersCanInvite;

  bool? _membersCanManageMembers;
  bool? get membersCanManageMembers => _$this._membersCanManageMembers;
  set membersCanManageMembers(covariant bool? membersCanManageMembers) =>
      _$this._membersCanManageMembers = membersCanManageMembers;

  bool? _membersCanEditAllEntries;
  bool? get membersCanEditAllEntries => _$this._membersCanEditAllEntries;
  set membersCanEditAllEntries(covariant bool? membersCanEditAllEntries) =>
      _$this._membersCanEditAllEntries = membersCanEditAllEntries;

  AgentAccessDto? _aiAccess;
  AgentAccessDto? get aiAccess => _$this._aiAccess;
  set aiAccess(covariant AgentAccessDto? aiAccess) =>
      _$this._aiAccess = aiAccess;

  $GroupSnapshotResponseBuilder() {
    $GroupSnapshotResponse._defaults(this);
  }

  $GroupSnapshotResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _name = $v.name;
      _baseCurrency = $v.baseCurrency;
      _membersCanInvite = $v.membersCanInvite;
      _membersCanManageMembers = $v.membersCanManageMembers;
      _membersCanEditAllEntries = $v.membersCanEditAllEntries;
      _aiAccess = $v.aiAccess;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant $GroupSnapshotResponse other) {
    _$v = other as _$$GroupSnapshotResponse;
  }

  @override
  void update(void Function($GroupSnapshotResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $GroupSnapshotResponse build() => _build();

  _$$GroupSnapshotResponse _build() {
    final _$result =
        _$v ??
        _$$GroupSnapshotResponse._(
          name: BuiltValueNullFieldError.checkNotNull(
            name,
            r'$GroupSnapshotResponse',
            'name',
          ),
          baseCurrency: BuiltValueNullFieldError.checkNotNull(
            baseCurrency,
            r'$GroupSnapshotResponse',
            'baseCurrency',
          ),
          membersCanInvite: BuiltValueNullFieldError.checkNotNull(
            membersCanInvite,
            r'$GroupSnapshotResponse',
            'membersCanInvite',
          ),
          membersCanManageMembers: BuiltValueNullFieldError.checkNotNull(
            membersCanManageMembers,
            r'$GroupSnapshotResponse',
            'membersCanManageMembers',
          ),
          membersCanEditAllEntries: BuiltValueNullFieldError.checkNotNull(
            membersCanEditAllEntries,
            r'$GroupSnapshotResponse',
            'membersCanEditAllEntries',
          ),
          aiAccess: aiAccess,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
