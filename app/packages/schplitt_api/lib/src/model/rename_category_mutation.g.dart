// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rename_category_mutation.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class RenameCategoryMutationBuilder {
  void replace(RenameCategoryMutation other);
  void update(void Function(RenameCategoryMutationBuilder) updates);
  String? get id;
  set id(String? id);

  String? get groupId;
  set groupId(String? groupId);

  String? get categoryId;
  set categoryId(String? categoryId);

  RenameCategoryRequestBuilder get category;
  set category(RenameCategoryRequestBuilder? category);
}

class _$$RenameCategoryMutation extends $RenameCategoryMutation {
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String categoryId;
  @override
  final RenameCategoryRequest category;

  factory _$$RenameCategoryMutation([
    void Function($RenameCategoryMutationBuilder)? updates,
  ]) => ($RenameCategoryMutationBuilder()..update(updates))._build();

  _$$RenameCategoryMutation._({
    required this.id,
    required this.groupId,
    required this.categoryId,
    required this.category,
  }) : super._();
  @override
  $RenameCategoryMutation rebuild(
    void Function($RenameCategoryMutationBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $RenameCategoryMutationBuilder toBuilder() =>
      $RenameCategoryMutationBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $RenameCategoryMutation &&
        id == other.id &&
        groupId == other.groupId &&
        categoryId == other.categoryId &&
        category == other.category;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jc(_$hash, category.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'$RenameCategoryMutation')
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('categoryId', categoryId)
          ..add('category', category))
        .toString();
  }
}

class $RenameCategoryMutationBuilder
    implements
        Builder<$RenameCategoryMutation, $RenameCategoryMutationBuilder>,
        RenameCategoryMutationBuilder {
  _$$RenameCategoryMutation? _$v;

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

  RenameCategoryRequestBuilder? _category;
  RenameCategoryRequestBuilder get category =>
      _$this._category ??= RenameCategoryRequestBuilder();
  set category(covariant RenameCategoryRequestBuilder? category) =>
      _$this._category = category;

  $RenameCategoryMutationBuilder() {
    $RenameCategoryMutation._defaults(this);
  }

  $RenameCategoryMutationBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _groupId = $v.groupId;
      _categoryId = $v.categoryId;
      _category = $v.category.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant $RenameCategoryMutation other) {
    _$v = other as _$$RenameCategoryMutation;
  }

  @override
  void update(void Function($RenameCategoryMutationBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $RenameCategoryMutation build() => _build();

  _$$RenameCategoryMutation _build() {
    _$$RenameCategoryMutation _$result;
    try {
      _$result =
          _$v ??
          _$$RenameCategoryMutation._(
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'$RenameCategoryMutation',
              'id',
            ),
            groupId: BuiltValueNullFieldError.checkNotNull(
              groupId,
              r'$RenameCategoryMutation',
              'groupId',
            ),
            categoryId: BuiltValueNullFieldError.checkNotNull(
              categoryId,
              r'$RenameCategoryMutation',
              'categoryId',
            ),
            category: category.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'category';
        category.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'$RenameCategoryMutation',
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
