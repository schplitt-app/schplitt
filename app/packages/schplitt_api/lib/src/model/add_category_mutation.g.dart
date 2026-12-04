// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'add_category_mutation.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class AddCategoryMutationBuilder {
  void replace(AddCategoryMutation other);
  void update(void Function(AddCategoryMutationBuilder) updates);
  String? get id;
  set id(String? id);

  String? get groupId;
  set groupId(String? groupId);

  String? get categoryId;
  set categoryId(String? categoryId);

  AddCategoryRequestBuilder get category;
  set category(AddCategoryRequestBuilder? category);
}

class _$$AddCategoryMutation extends $AddCategoryMutation {
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String categoryId;
  @override
  final AddCategoryRequest category;

  factory _$$AddCategoryMutation([
    void Function($AddCategoryMutationBuilder)? updates,
  ]) => ($AddCategoryMutationBuilder()..update(updates))._build();

  _$$AddCategoryMutation._({
    required this.id,
    required this.groupId,
    required this.categoryId,
    required this.category,
  }) : super._();
  @override
  $AddCategoryMutation rebuild(
    void Function($AddCategoryMutationBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $AddCategoryMutationBuilder toBuilder() =>
      $AddCategoryMutationBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $AddCategoryMutation &&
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
    return (newBuiltValueToStringHelper(r'$AddCategoryMutation')
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('categoryId', categoryId)
          ..add('category', category))
        .toString();
  }
}

class $AddCategoryMutationBuilder
    implements
        Builder<$AddCategoryMutation, $AddCategoryMutationBuilder>,
        AddCategoryMutationBuilder {
  _$$AddCategoryMutation? _$v;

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

  AddCategoryRequestBuilder? _category;
  AddCategoryRequestBuilder get category =>
      _$this._category ??= AddCategoryRequestBuilder();
  set category(covariant AddCategoryRequestBuilder? category) =>
      _$this._category = category;

  $AddCategoryMutationBuilder() {
    $AddCategoryMutation._defaults(this);
  }

  $AddCategoryMutationBuilder get _$this {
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
  void replace(covariant $AddCategoryMutation other) {
    _$v = other as _$$AddCategoryMutation;
  }

  @override
  void update(void Function($AddCategoryMutationBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $AddCategoryMutation build() => _build();

  _$$AddCategoryMutation _build() {
    _$$AddCategoryMutation _$result;
    try {
      _$result =
          _$v ??
          _$$AddCategoryMutation._(
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'$AddCategoryMutation',
              'id',
            ),
            groupId: BuiltValueNullFieldError.checkNotNull(
              groupId,
              r'$AddCategoryMutation',
              'groupId',
            ),
            categoryId: BuiltValueNullFieldError.checkNotNull(
              categoryId,
              r'$AddCategoryMutation',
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
          r'$AddCategoryMutation',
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
