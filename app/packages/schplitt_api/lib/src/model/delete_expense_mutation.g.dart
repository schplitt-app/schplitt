// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delete_expense_mutation.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class DeleteExpenseMutationBuilder {
  void replace(DeleteExpenseMutation other);
  void update(void Function(DeleteExpenseMutationBuilder) updates);
  String? get id;
  set id(String? id);

  String? get groupId;
  set groupId(String? groupId);

  String? get expenseId;
  set expenseId(String? expenseId);

  int? get version;
  set version(int? version);
}

class _$$DeleteExpenseMutation extends $DeleteExpenseMutation {
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String expenseId;
  @override
  final int version;

  factory _$$DeleteExpenseMutation([
    void Function($DeleteExpenseMutationBuilder)? updates,
  ]) => ($DeleteExpenseMutationBuilder()..update(updates))._build();

  _$$DeleteExpenseMutation._({
    required this.id,
    required this.groupId,
    required this.expenseId,
    required this.version,
  }) : super._();
  @override
  $DeleteExpenseMutation rebuild(
    void Function($DeleteExpenseMutationBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $DeleteExpenseMutationBuilder toBuilder() =>
      $DeleteExpenseMutationBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $DeleteExpenseMutation &&
        id == other.id &&
        groupId == other.groupId &&
        expenseId == other.expenseId &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, expenseId.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'$DeleteExpenseMutation')
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('expenseId', expenseId)
          ..add('version', version))
        .toString();
  }
}

class $DeleteExpenseMutationBuilder
    implements
        Builder<$DeleteExpenseMutation, $DeleteExpenseMutationBuilder>,
        DeleteExpenseMutationBuilder {
  _$$DeleteExpenseMutation? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

  String? _groupId;
  String? get groupId => _$this._groupId;
  set groupId(covariant String? groupId) => _$this._groupId = groupId;

  String? _expenseId;
  String? get expenseId => _$this._expenseId;
  set expenseId(covariant String? expenseId) => _$this._expenseId = expenseId;

  int? _version;
  int? get version => _$this._version;
  set version(covariant int? version) => _$this._version = version;

  $DeleteExpenseMutationBuilder() {
    $DeleteExpenseMutation._defaults(this);
  }

  $DeleteExpenseMutationBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _groupId = $v.groupId;
      _expenseId = $v.expenseId;
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant $DeleteExpenseMutation other) {
    _$v = other as _$$DeleteExpenseMutation;
  }

  @override
  void update(void Function($DeleteExpenseMutationBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $DeleteExpenseMutation build() => _build();

  _$$DeleteExpenseMutation _build() {
    final _$result =
        _$v ??
        _$$DeleteExpenseMutation._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'$DeleteExpenseMutation',
            'id',
          ),
          groupId: BuiltValueNullFieldError.checkNotNull(
            groupId,
            r'$DeleteExpenseMutation',
            'groupId',
          ),
          expenseId: BuiltValueNullFieldError.checkNotNull(
            expenseId,
            r'$DeleteExpenseMutation',
            'expenseId',
          ),
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'$DeleteExpenseMutation',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
