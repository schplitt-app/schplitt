// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'remove_member_mutation.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class RemoveMemberMutationBuilder {
  void replace(RemoveMemberMutation other);
  void update(void Function(RemoveMemberMutationBuilder) updates);
  String? get id;
  set id(String? id);

  String? get groupId;
  set groupId(String? groupId);

  String? get memberId;
  set memberId(String? memberId);

  int? get version;
  set version(int? version);
}

class _$$RemoveMemberMutation extends $RemoveMemberMutation {
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String memberId;
  @override
  final int version;

  factory _$$RemoveMemberMutation([
    void Function($RemoveMemberMutationBuilder)? updates,
  ]) => ($RemoveMemberMutationBuilder()..update(updates))._build();

  _$$RemoveMemberMutation._({
    required this.id,
    required this.groupId,
    required this.memberId,
    required this.version,
  }) : super._();
  @override
  $RemoveMemberMutation rebuild(
    void Function($RemoveMemberMutationBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $RemoveMemberMutationBuilder toBuilder() =>
      $RemoveMemberMutationBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $RemoveMemberMutation &&
        id == other.id &&
        groupId == other.groupId &&
        memberId == other.memberId &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, memberId.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'$RemoveMemberMutation')
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('memberId', memberId)
          ..add('version', version))
        .toString();
  }
}

class $RemoveMemberMutationBuilder
    implements
        Builder<$RemoveMemberMutation, $RemoveMemberMutationBuilder>,
        RemoveMemberMutationBuilder {
  _$$RemoveMemberMutation? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

  String? _groupId;
  String? get groupId => _$this._groupId;
  set groupId(covariant String? groupId) => _$this._groupId = groupId;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(covariant String? memberId) => _$this._memberId = memberId;

  int? _version;
  int? get version => _$this._version;
  set version(covariant int? version) => _$this._version = version;

  $RemoveMemberMutationBuilder() {
    $RemoveMemberMutation._defaults(this);
  }

  $RemoveMemberMutationBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _groupId = $v.groupId;
      _memberId = $v.memberId;
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant $RemoveMemberMutation other) {
    _$v = other as _$$RemoveMemberMutation;
  }

  @override
  void update(void Function($RemoveMemberMutationBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $RemoveMemberMutation build() => _build();

  _$$RemoveMemberMutation _build() {
    final _$result =
        _$v ??
        _$$RemoveMemberMutation._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'$RemoveMemberMutation',
            'id',
          ),
          groupId: BuiltValueNullFieldError.checkNotNull(
            groupId,
            r'$RemoveMemberMutation',
            'groupId',
          ),
          memberId: BuiltValueNullFieldError.checkNotNull(
            memberId,
            r'$RemoveMemberMutation',
            'memberId',
          ),
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'$RemoveMemberMutation',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
