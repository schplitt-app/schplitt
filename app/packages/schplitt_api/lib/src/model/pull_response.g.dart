// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pull_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$PullResponse extends PullResponse {
  @override
  final GroupResponse group;
  @override
  final BuiltList<CategoryResponse> categories;
  @override
  final BuiltList<ExpenseResponse> expenses;
  @override
  final BuiltList<PaymentResponse> payments;
  @override
  final BuiltList<ReceiptResponse> receipts;
  @override
  final BuiltList<String> deletedExpenseIds;
  @override
  final BuiltList<String> deletedPaymentIds;
  @override
  final BuiltList<String> deletedReceiptIds;
  @override
  final String cursor;
  @override
  final bool complete;
  @override
  final String? nextPage;

  factory _$PullResponse([void Function(PullResponseBuilder)? updates]) =>
      (PullResponseBuilder()..update(updates))._build();

  _$PullResponse._({
    required this.group,
    required this.categories,
    required this.expenses,
    required this.payments,
    required this.receipts,
    required this.deletedExpenseIds,
    required this.deletedPaymentIds,
    required this.deletedReceiptIds,
    required this.cursor,
    required this.complete,
    this.nextPage,
  }) : super._();
  @override
  PullResponse rebuild(void Function(PullResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  PullResponseBuilder toBuilder() => PullResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is PullResponse &&
        group == other.group &&
        categories == other.categories &&
        expenses == other.expenses &&
        payments == other.payments &&
        receipts == other.receipts &&
        deletedExpenseIds == other.deletedExpenseIds &&
        deletedPaymentIds == other.deletedPaymentIds &&
        deletedReceiptIds == other.deletedReceiptIds &&
        cursor == other.cursor &&
        complete == other.complete &&
        nextPage == other.nextPage;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, group.hashCode);
    _$hash = $jc(_$hash, categories.hashCode);
    _$hash = $jc(_$hash, expenses.hashCode);
    _$hash = $jc(_$hash, payments.hashCode);
    _$hash = $jc(_$hash, receipts.hashCode);
    _$hash = $jc(_$hash, deletedExpenseIds.hashCode);
    _$hash = $jc(_$hash, deletedPaymentIds.hashCode);
    _$hash = $jc(_$hash, deletedReceiptIds.hashCode);
    _$hash = $jc(_$hash, cursor.hashCode);
    _$hash = $jc(_$hash, complete.hashCode);
    _$hash = $jc(_$hash, nextPage.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'PullResponse')
          ..add('group', group)
          ..add('categories', categories)
          ..add('expenses', expenses)
          ..add('payments', payments)
          ..add('receipts', receipts)
          ..add('deletedExpenseIds', deletedExpenseIds)
          ..add('deletedPaymentIds', deletedPaymentIds)
          ..add('deletedReceiptIds', deletedReceiptIds)
          ..add('cursor', cursor)
          ..add('complete', complete)
          ..add('nextPage', nextPage))
        .toString();
  }
}

class PullResponseBuilder
    implements Builder<PullResponse, PullResponseBuilder> {
  _$PullResponse? _$v;

  GroupResponseBuilder? _group;
  GroupResponseBuilder get group => _$this._group ??= GroupResponseBuilder();
  set group(GroupResponseBuilder? group) => _$this._group = group;

  ListBuilder<CategoryResponse>? _categories;
  ListBuilder<CategoryResponse> get categories =>
      _$this._categories ??= ListBuilder<CategoryResponse>();
  set categories(ListBuilder<CategoryResponse>? categories) =>
      _$this._categories = categories;

  ListBuilder<ExpenseResponse>? _expenses;
  ListBuilder<ExpenseResponse> get expenses =>
      _$this._expenses ??= ListBuilder<ExpenseResponse>();
  set expenses(ListBuilder<ExpenseResponse>? expenses) =>
      _$this._expenses = expenses;

  ListBuilder<PaymentResponse>? _payments;
  ListBuilder<PaymentResponse> get payments =>
      _$this._payments ??= ListBuilder<PaymentResponse>();
  set payments(ListBuilder<PaymentResponse>? payments) =>
      _$this._payments = payments;

  ListBuilder<ReceiptResponse>? _receipts;
  ListBuilder<ReceiptResponse> get receipts =>
      _$this._receipts ??= ListBuilder<ReceiptResponse>();
  set receipts(ListBuilder<ReceiptResponse>? receipts) =>
      _$this._receipts = receipts;

  ListBuilder<String>? _deletedExpenseIds;
  ListBuilder<String> get deletedExpenseIds =>
      _$this._deletedExpenseIds ??= ListBuilder<String>();
  set deletedExpenseIds(ListBuilder<String>? deletedExpenseIds) =>
      _$this._deletedExpenseIds = deletedExpenseIds;

  ListBuilder<String>? _deletedPaymentIds;
  ListBuilder<String> get deletedPaymentIds =>
      _$this._deletedPaymentIds ??= ListBuilder<String>();
  set deletedPaymentIds(ListBuilder<String>? deletedPaymentIds) =>
      _$this._deletedPaymentIds = deletedPaymentIds;

  ListBuilder<String>? _deletedReceiptIds;
  ListBuilder<String> get deletedReceiptIds =>
      _$this._deletedReceiptIds ??= ListBuilder<String>();
  set deletedReceiptIds(ListBuilder<String>? deletedReceiptIds) =>
      _$this._deletedReceiptIds = deletedReceiptIds;

  String? _cursor;
  String? get cursor => _$this._cursor;
  set cursor(String? cursor) => _$this._cursor = cursor;

  bool? _complete;
  bool? get complete => _$this._complete;
  set complete(bool? complete) => _$this._complete = complete;

  String? _nextPage;
  String? get nextPage => _$this._nextPage;
  set nextPage(String? nextPage) => _$this._nextPage = nextPage;

  PullResponseBuilder() {
    PullResponse._defaults(this);
  }

  PullResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _group = $v.group.toBuilder();
      _categories = $v.categories.toBuilder();
      _expenses = $v.expenses.toBuilder();
      _payments = $v.payments.toBuilder();
      _receipts = $v.receipts.toBuilder();
      _deletedExpenseIds = $v.deletedExpenseIds.toBuilder();
      _deletedPaymentIds = $v.deletedPaymentIds.toBuilder();
      _deletedReceiptIds = $v.deletedReceiptIds.toBuilder();
      _cursor = $v.cursor;
      _complete = $v.complete;
      _nextPage = $v.nextPage;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(PullResponse other) {
    _$v = other as _$PullResponse;
  }

  @override
  void update(void Function(PullResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  PullResponse build() => _build();

  _$PullResponse _build() {
    _$PullResponse _$result;
    try {
      _$result =
          _$v ??
          _$PullResponse._(
            group: group.build(),
            categories: categories.build(),
            expenses: expenses.build(),
            payments: payments.build(),
            receipts: receipts.build(),
            deletedExpenseIds: deletedExpenseIds.build(),
            deletedPaymentIds: deletedPaymentIds.build(),
            deletedReceiptIds: deletedReceiptIds.build(),
            cursor: BuiltValueNullFieldError.checkNotNull(
              cursor,
              r'PullResponse',
              'cursor',
            ),
            complete: BuiltValueNullFieldError.checkNotNull(
              complete,
              r'PullResponse',
              'complete',
            ),
            nextPage: nextPage,
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'group';
        group.build();
        _$failedField = 'categories';
        categories.build();
        _$failedField = 'expenses';
        expenses.build();
        _$failedField = 'payments';
        payments.build();
        _$failedField = 'receipts';
        receipts.build();
        _$failedField = 'deletedExpenseIds';
        deletedExpenseIds.build();
        _$failedField = 'deletedPaymentIds';
        deletedPaymentIds.build();
        _$failedField = 'deletedReceiptIds';
        deletedReceiptIds.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'PullResponse',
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
