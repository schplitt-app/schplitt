// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'month_sum_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$MonthSumResponse extends MonthSumResponse {
  @override
  final String month;
  @override
  final int amount;
  @override
  final BuiltList<CategorySumResponse> categories;

  factory _$MonthSumResponse([
    void Function(MonthSumResponseBuilder)? updates,
  ]) => (MonthSumResponseBuilder()..update(updates))._build();

  _$MonthSumResponse._({
    required this.month,
    required this.amount,
    required this.categories,
  }) : super._();
  @override
  MonthSumResponse rebuild(void Function(MonthSumResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  MonthSumResponseBuilder toBuilder() =>
      MonthSumResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MonthSumResponse &&
        month == other.month &&
        amount == other.amount &&
        categories == other.categories;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, month.hashCode);
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jc(_$hash, categories.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'MonthSumResponse')
          ..add('month', month)
          ..add('amount', amount)
          ..add('categories', categories))
        .toString();
  }
}

class MonthSumResponseBuilder
    implements Builder<MonthSumResponse, MonthSumResponseBuilder> {
  _$MonthSumResponse? _$v;

  String? _month;
  String? get month => _$this._month;
  set month(String? month) => _$this._month = month;

  int? _amount;
  int? get amount => _$this._amount;
  set amount(int? amount) => _$this._amount = amount;

  ListBuilder<CategorySumResponse>? _categories;
  ListBuilder<CategorySumResponse> get categories =>
      _$this._categories ??= ListBuilder<CategorySumResponse>();
  set categories(ListBuilder<CategorySumResponse>? categories) =>
      _$this._categories = categories;

  MonthSumResponseBuilder() {
    MonthSumResponse._defaults(this);
  }

  MonthSumResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _month = $v.month;
      _amount = $v.amount;
      _categories = $v.categories.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(MonthSumResponse other) {
    _$v = other as _$MonthSumResponse;
  }

  @override
  void update(void Function(MonthSumResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MonthSumResponse build() => _build();

  _$MonthSumResponse _build() {
    _$MonthSumResponse _$result;
    try {
      _$result =
          _$v ??
          _$MonthSumResponse._(
            month: BuiltValueNullFieldError.checkNotNull(
              month,
              r'MonthSumResponse',
              'month',
            ),
            amount: BuiltValueNullFieldError.checkNotNull(
              amount,
              r'MonthSumResponse',
              'amount',
            ),
            categories: categories.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'categories';
        categories.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'MonthSumResponse',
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
