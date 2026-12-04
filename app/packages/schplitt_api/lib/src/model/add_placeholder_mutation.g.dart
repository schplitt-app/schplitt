// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'add_placeholder_mutation.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class AddPlaceholderMutationBuilder {
  void replace(AddPlaceholderMutation other);
  void update(void Function(AddPlaceholderMutationBuilder) updates);
  String? get id;
  set id(String? id);

  String? get groupId;
  set groupId(String? groupId);

  String? get memberId;
  set memberId(String? memberId);

  AddPlaceholderRequestBuilder get member;
  set member(AddPlaceholderRequestBuilder? member);
}

class _$$AddPlaceholderMutation extends $AddPlaceholderMutation {
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String memberId;
  @override
  final AddPlaceholderRequest member;

  factory _$$AddPlaceholderMutation([
    void Function($AddPlaceholderMutationBuilder)? updates,
  ]) => ($AddPlaceholderMutationBuilder()..update(updates))._build();

  _$$AddPlaceholderMutation._({
    required this.id,
    required this.groupId,
    required this.memberId,
    required this.member,
  }) : super._();
  @override
  $AddPlaceholderMutation rebuild(
    void Function($AddPlaceholderMutationBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $AddPlaceholderMutationBuilder toBuilder() =>
      $AddPlaceholderMutationBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $AddPlaceholderMutation &&
        id == other.id &&
        groupId == other.groupId &&
        memberId == other.memberId &&
        member == other.member;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, memberId.hashCode);
    _$hash = $jc(_$hash, member.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'$AddPlaceholderMutation')
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('memberId', memberId)
          ..add('member', member))
        .toString();
  }
}

class $AddPlaceholderMutationBuilder
    implements
        Builder<$AddPlaceholderMutation, $AddPlaceholderMutationBuilder>,
        AddPlaceholderMutationBuilder {
  _$$AddPlaceholderMutation? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

  String? _groupId;
  String? get groupId => _$this._groupId;
  set groupId(covariant String? groupId) => _$this._groupId = groupId;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(covariant String? memberId) => _$this._memberId = memberId;

  AddPlaceholderRequestBuilder? _member;
  AddPlaceholderRequestBuilder get member =>
      _$this._member ??= AddPlaceholderRequestBuilder();
  set member(covariant AddPlaceholderRequestBuilder? member) =>
      _$this._member = member;

  $AddPlaceholderMutationBuilder() {
    $AddPlaceholderMutation._defaults(this);
  }

  $AddPlaceholderMutationBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _groupId = $v.groupId;
      _memberId = $v.memberId;
      _member = $v.member.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant $AddPlaceholderMutation other) {
    _$v = other as _$$AddPlaceholderMutation;
  }

  @override
  void update(void Function($AddPlaceholderMutationBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $AddPlaceholderMutation build() => _build();

  _$$AddPlaceholderMutation _build() {
    _$$AddPlaceholderMutation _$result;
    try {
      _$result =
          _$v ??
          _$$AddPlaceholderMutation._(
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'$AddPlaceholderMutation',
              'id',
            ),
            groupId: BuiltValueNullFieldError.checkNotNull(
              groupId,
              r'$AddPlaceholderMutation',
              'groupId',
            ),
            memberId: BuiltValueNullFieldError.checkNotNull(
              memberId,
              r'$AddPlaceholderMutation',
              'memberId',
            ),
            member: member.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'member';
        member.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'$AddPlaceholderMutation',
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
