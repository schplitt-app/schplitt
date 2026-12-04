// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'statistics_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$StatisticsResponse extends StatisticsResponse {
  @override
  final String currency;
  @override
  final int total;
  @override
  final BuiltList<CategorySumResponse> categories;
  @override
  final BuiltList<MonthSumResponse> months;
  @override
  final BuiltList<MemberSumResponse> members;

  factory _$StatisticsResponse([
    void Function(StatisticsResponseBuilder)? updates,
  ]) => (StatisticsResponseBuilder()..update(updates))._build();

  _$StatisticsResponse._({
    required this.currency,
    required this.total,
    required this.categories,
    required this.months,
    required this.members,
  }) : super._();
  @override
  StatisticsResponse rebuild(
    void Function(StatisticsResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  StatisticsResponseBuilder toBuilder() =>
      StatisticsResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is StatisticsResponse &&
        currency == other.currency &&
        total == other.total &&
        categories == other.categories &&
        months == other.months &&
        members == other.members;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, currency.hashCode);
    _$hash = $jc(_$hash, total.hashCode);
    _$hash = $jc(_$hash, categories.hashCode);
    _$hash = $jc(_$hash, months.hashCode);
    _$hash = $jc(_$hash, members.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'StatisticsResponse')
          ..add('currency', currency)
          ..add('total', total)
          ..add('categories', categories)
          ..add('months', months)
          ..add('members', members))
        .toString();
  }
}

class StatisticsResponseBuilder
    implements Builder<StatisticsResponse, StatisticsResponseBuilder> {
  _$StatisticsResponse? _$v;

  String? _currency;
  String? get currency => _$this._currency;
  set currency(String? currency) => _$this._currency = currency;

  int? _total;
  int? get total => _$this._total;
  set total(int? total) => _$this._total = total;

  ListBuilder<CategorySumResponse>? _categories;
  ListBuilder<CategorySumResponse> get categories =>
      _$this._categories ??= ListBuilder<CategorySumResponse>();
  set categories(ListBuilder<CategorySumResponse>? categories) =>
      _$this._categories = categories;

  ListBuilder<MonthSumResponse>? _months;
  ListBuilder<MonthSumResponse> get months =>
      _$this._months ??= ListBuilder<MonthSumResponse>();
  set months(ListBuilder<MonthSumResponse>? months) => _$this._months = months;

  ListBuilder<MemberSumResponse>? _members;
  ListBuilder<MemberSumResponse> get members =>
      _$this._members ??= ListBuilder<MemberSumResponse>();
  set members(ListBuilder<MemberSumResponse>? members) =>
      _$this._members = members;

  StatisticsResponseBuilder() {
    StatisticsResponse._defaults(this);
  }

  StatisticsResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _currency = $v.currency;
      _total = $v.total;
      _categories = $v.categories.toBuilder();
      _months = $v.months.toBuilder();
      _members = $v.members.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(StatisticsResponse other) {
    _$v = other as _$StatisticsResponse;
  }

  @override
  void update(void Function(StatisticsResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  StatisticsResponse build() => _build();

  _$StatisticsResponse _build() {
    _$StatisticsResponse _$result;
    try {
      _$result =
          _$v ??
          _$StatisticsResponse._(
            currency: BuiltValueNullFieldError.checkNotNull(
              currency,
              r'StatisticsResponse',
              'currency',
            ),
            total: BuiltValueNullFieldError.checkNotNull(
              total,
              r'StatisticsResponse',
              'total',
            ),
            categories: categories.build(),
            months: months.build(),
            members: members.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'categories';
        categories.build();
        _$failedField = 'months';
        months.build();
        _$failedField = 'members';
        members.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'StatisticsResponse',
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
