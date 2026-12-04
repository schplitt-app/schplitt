// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'category_sum_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CategorySumResponse extends CategorySumResponse {
  @override
  final String? categoryId;
  @override
  final int amount;

  factory _$CategorySumResponse([
    void Function(CategorySumResponseBuilder)? updates,
  ]) => (CategorySumResponseBuilder()..update(updates))._build();

  _$CategorySumResponse._({this.categoryId, required this.amount}) : super._();
  @override
  CategorySumResponse rebuild(
    void Function(CategorySumResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  CategorySumResponseBuilder toBuilder() =>
      CategorySumResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CategorySumResponse &&
        categoryId == other.categoryId &&
        amount == other.amount;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CategorySumResponse')
          ..add('categoryId', categoryId)
          ..add('amount', amount))
        .toString();
  }
}

class CategorySumResponseBuilder
    implements Builder<CategorySumResponse, CategorySumResponseBuilder> {
  _$CategorySumResponse? _$v;

  String? _categoryId;
  String? get categoryId => _$this._categoryId;
  set categoryId(String? categoryId) => _$this._categoryId = categoryId;

  int? _amount;
  int? get amount => _$this._amount;
  set amount(int? amount) => _$this._amount = amount;

  CategorySumResponseBuilder() {
    CategorySumResponse._defaults(this);
  }

  CategorySumResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _categoryId = $v.categoryId;
      _amount = $v.amount;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CategorySumResponse other) {
    _$v = other as _$CategorySumResponse;
  }

  @override
  void update(void Function(CategorySumResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CategorySumResponse build() => _build();

  _$CategorySumResponse _build() {
    final _$result =
        _$v ??
        _$CategorySumResponse._(
          categoryId: categoryId,
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'CategorySumResponse',
            'amount',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
