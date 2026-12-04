// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_expense_mutation.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class CreateExpenseMutationBuilder {
  void replace(CreateExpenseMutation other);
  void update(void Function(CreateExpenseMutationBuilder) updates);
  String? get id;
  set id(String? id);

  String? get groupId;
  set groupId(String? groupId);

  String? get expenseId;
  set expenseId(String? expenseId);

  CreateExpenseRequestBuilder get expense;
  set expense(CreateExpenseRequestBuilder? expense);
}

class _$$CreateExpenseMutation extends $CreateExpenseMutation {
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String expenseId;
  @override
  final CreateExpenseRequest expense;

  factory _$$CreateExpenseMutation([
    void Function($CreateExpenseMutationBuilder)? updates,
  ]) => ($CreateExpenseMutationBuilder()..update(updates))._build();

  _$$CreateExpenseMutation._({
    required this.id,
    required this.groupId,
    required this.expenseId,
    required this.expense,
  }) : super._();
  @override
  $CreateExpenseMutation rebuild(
    void Function($CreateExpenseMutationBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $CreateExpenseMutationBuilder toBuilder() =>
      $CreateExpenseMutationBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $CreateExpenseMutation &&
        id == other.id &&
        groupId == other.groupId &&
        expenseId == other.expenseId &&
        expense == other.expense;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, expenseId.hashCode);
    _$hash = $jc(_$hash, expense.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'$CreateExpenseMutation')
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('expenseId', expenseId)
          ..add('expense', expense))
        .toString();
  }
}

class $CreateExpenseMutationBuilder
    implements
        Builder<$CreateExpenseMutation, $CreateExpenseMutationBuilder>,
        CreateExpenseMutationBuilder {
  _$$CreateExpenseMutation? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

  String? _groupId;
  String? get groupId => _$this._groupId;
  set groupId(covariant String? groupId) => _$this._groupId = groupId;

  String? _expenseId;
  String? get expenseId => _$this._expenseId;
  set expenseId(covariant String? expenseId) => _$this._expenseId = expenseId;

  CreateExpenseRequestBuilder? _expense;
  CreateExpenseRequestBuilder get expense =>
      _$this._expense ??= CreateExpenseRequestBuilder();
  set expense(covariant CreateExpenseRequestBuilder? expense) =>
      _$this._expense = expense;

  $CreateExpenseMutationBuilder() {
    $CreateExpenseMutation._defaults(this);
  }

  $CreateExpenseMutationBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _groupId = $v.groupId;
      _expenseId = $v.expenseId;
      _expense = $v.expense.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant $CreateExpenseMutation other) {
    _$v = other as _$$CreateExpenseMutation;
  }

  @override
  void update(void Function($CreateExpenseMutationBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $CreateExpenseMutation build() => _build();

  _$$CreateExpenseMutation _build() {
    _$$CreateExpenseMutation _$result;
    try {
      _$result =
          _$v ??
          _$$CreateExpenseMutation._(
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'$CreateExpenseMutation',
              'id',
            ),
            groupId: BuiltValueNullFieldError.checkNotNull(
              groupId,
              r'$CreateExpenseMutation',
              'groupId',
            ),
            expenseId: BuiltValueNullFieldError.checkNotNull(
              expenseId,
              r'$CreateExpenseMutation',
              'expenseId',
            ),
            expense: expense.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'expense';
        expense.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'$CreateExpenseMutation',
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
