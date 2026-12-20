// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'restore_category_mutation.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class RestoreCategoryMutationBuilder {
  void replace(RestoreCategoryMutation other);
  void update(void Function(RestoreCategoryMutationBuilder) updates);
  String? get id;
  set id(String? id);

  String? get groupId;
  set groupId(String? groupId);

  String? get categoryId;
  set categoryId(String? categoryId);
}

class _$$RestoreCategoryMutation extends $RestoreCategoryMutation {
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String categoryId;

  factory _$$RestoreCategoryMutation([
    void Function($RestoreCategoryMutationBuilder)? updates,
  ]) => ($RestoreCategoryMutationBuilder()..update(updates))._build();

  _$$RestoreCategoryMutation._({
    required this.id,
    required this.groupId,
    required this.categoryId,
  }) : super._();
  @override
  $RestoreCategoryMutation rebuild(
    void Function($RestoreCategoryMutationBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $RestoreCategoryMutationBuilder toBuilder() =>
      $RestoreCategoryMutationBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $RestoreCategoryMutation &&
        id == other.id &&
        groupId == other.groupId &&
        categoryId == other.categoryId;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'$RestoreCategoryMutation')
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('categoryId', categoryId))
        .toString();
  }
}

class $RestoreCategoryMutationBuilder
    implements
        Builder<$RestoreCategoryMutation, $RestoreCategoryMutationBuilder>,
        RestoreCategoryMutationBuilder {
  _$$RestoreCategoryMutation? _$v;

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

  $RestoreCategoryMutationBuilder() {
    $RestoreCategoryMutation._defaults(this);
  }

  $RestoreCategoryMutationBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _groupId = $v.groupId;
      _categoryId = $v.categoryId;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant $RestoreCategoryMutation other) {
    _$v = other as _$$RestoreCategoryMutation;
  }

  @override
  void update(void Function($RestoreCategoryMutationBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $RestoreCategoryMutation build() => _build();

  _$$RestoreCategoryMutation _build() {
    final _$result =
        _$v ??
        _$$RestoreCategoryMutation._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'$RestoreCategoryMutation',
            'id',
          ),
          groupId: BuiltValueNullFieldError.checkNotNull(
            groupId,
            r'$RestoreCategoryMutation',
            'groupId',
          ),
          categoryId: BuiltValueNullFieldError.checkNotNull(
            categoryId,
            r'$RestoreCategoryMutation',
            'categoryId',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
