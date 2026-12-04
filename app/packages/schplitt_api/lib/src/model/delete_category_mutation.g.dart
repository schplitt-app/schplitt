// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delete_category_mutation.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class DeleteCategoryMutationBuilder {
  void replace(DeleteCategoryMutation other);
  void update(void Function(DeleteCategoryMutationBuilder) updates);
  String? get id;
  set id(String? id);

  String? get groupId;
  set groupId(String? groupId);

  String? get categoryId;
  set categoryId(String? categoryId);

  int? get version;
  set version(int? version);
}

class _$$DeleteCategoryMutation extends $DeleteCategoryMutation {
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String categoryId;
  @override
  final int version;

  factory _$$DeleteCategoryMutation([
    void Function($DeleteCategoryMutationBuilder)? updates,
  ]) => ($DeleteCategoryMutationBuilder()..update(updates))._build();

  _$$DeleteCategoryMutation._({
    required this.id,
    required this.groupId,
    required this.categoryId,
    required this.version,
  }) : super._();
  @override
  $DeleteCategoryMutation rebuild(
    void Function($DeleteCategoryMutationBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $DeleteCategoryMutationBuilder toBuilder() =>
      $DeleteCategoryMutationBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $DeleteCategoryMutation &&
        id == other.id &&
        groupId == other.groupId &&
        categoryId == other.categoryId &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'$DeleteCategoryMutation')
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('categoryId', categoryId)
          ..add('version', version))
        .toString();
  }
}

class $DeleteCategoryMutationBuilder
    implements
        Builder<$DeleteCategoryMutation, $DeleteCategoryMutationBuilder>,
        DeleteCategoryMutationBuilder {
  _$$DeleteCategoryMutation? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

  String? _groupId;
  String? get groupId => _$this._groupId;
  set groupId(covariant String? groupId) => _$this._groupId = groupId;

  String? _categoryId;
  String? get categoryId => _$this._categoryId;
  set categoryId(covariant String? categoryId) =>
      _$this._categoryId = categoryId;

  int? _version;
  int? get version => _$this._version;
  set version(covariant int? version) => _$this._version = version;

  $DeleteCategoryMutationBuilder() {
    $DeleteCategoryMutation._defaults(this);
  }

  $DeleteCategoryMutationBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _groupId = $v.groupId;
      _categoryId = $v.categoryId;
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant $DeleteCategoryMutation other) {
    _$v = other as _$$DeleteCategoryMutation;
  }

  @override
  void update(void Function($DeleteCategoryMutationBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $DeleteCategoryMutation build() => _build();

  _$$DeleteCategoryMutation _build() {
    final _$result =
        _$v ??
        _$$DeleteCategoryMutation._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'$DeleteCategoryMutation',
            'id',
          ),
          groupId: BuiltValueNullFieldError.checkNotNull(
            groupId,
            r'$DeleteCategoryMutation',
            'groupId',
          ),
          categoryId: BuiltValueNullFieldError.checkNotNull(
            categoryId,
            r'$DeleteCategoryMutation',
            'categoryId',
          ),
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'$DeleteCategoryMutation',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
