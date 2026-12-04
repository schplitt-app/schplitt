// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'expense_page_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ExpensePageResponse extends ExpensePageResponse {
  @override
  final BuiltList<ExpenseResponse> expenses;
  @override
  final String? nextCursor;

  factory _$ExpensePageResponse([
    void Function(ExpensePageResponseBuilder)? updates,
  ]) => (ExpensePageResponseBuilder()..update(updates))._build();

  _$ExpensePageResponse._({required this.expenses, this.nextCursor})
    : super._();
  @override
  ExpensePageResponse rebuild(
    void Function(ExpensePageResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  ExpensePageResponseBuilder toBuilder() =>
      ExpensePageResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ExpensePageResponse &&
        expenses == other.expenses &&
        nextCursor == other.nextCursor;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, expenses.hashCode);
    _$hash = $jc(_$hash, nextCursor.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ExpensePageResponse')
          ..add('expenses', expenses)
          ..add('nextCursor', nextCursor))
        .toString();
  }
}

class ExpensePageResponseBuilder
    implements Builder<ExpensePageResponse, ExpensePageResponseBuilder> {
  _$ExpensePageResponse? _$v;

  ListBuilder<ExpenseResponse>? _expenses;
  ListBuilder<ExpenseResponse> get expenses =>
      _$this._expenses ??= ListBuilder<ExpenseResponse>();
  set expenses(ListBuilder<ExpenseResponse>? expenses) =>
      _$this._expenses = expenses;

  String? _nextCursor;
  String? get nextCursor => _$this._nextCursor;
  set nextCursor(String? nextCursor) => _$this._nextCursor = nextCursor;

  ExpensePageResponseBuilder() {
    ExpensePageResponse._defaults(this);
  }

  ExpensePageResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _expenses = $v.expenses.toBuilder();
      _nextCursor = $v.nextCursor;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ExpensePageResponse other) {
    _$v = other as _$ExpensePageResponse;
  }

  @override
  void update(void Function(ExpensePageResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ExpensePageResponse build() => _build();

  _$ExpensePageResponse _build() {
    _$ExpensePageResponse _$result;
    try {
      _$result =
          _$v ??
          _$ExpensePageResponse._(
            expenses: expenses.build(),
            nextCursor: nextCursor,
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'expenses';
        expenses.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'ExpensePageResponse',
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
