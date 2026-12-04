// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_expense_mutation.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class UpdateExpenseMutationBuilder {
  void replace(UpdateExpenseMutation other);
  void update(void Function(UpdateExpenseMutationBuilder) updates);
  String? get id;
  set id(String? id);

  String? get groupId;
  set groupId(String? groupId);

  String? get expenseId;
  set expenseId(String? expenseId);

  UpdateExpenseRequestBuilder get expense;
  set expense(UpdateExpenseRequestBuilder? expense);
}

class _$$UpdateExpenseMutation extends $UpdateExpenseMutation {
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String expenseId;
  @override
  final UpdateExpenseRequest expense;

  factory _$$UpdateExpenseMutation([
    void Function($UpdateExpenseMutationBuilder)? updates,
  ]) => ($UpdateExpenseMutationBuilder()..update(updates))._build();

  _$$UpdateExpenseMutation._({
    required this.id,
    required this.groupId,
    required this.expenseId,
    required this.expense,
  }) : super._();
  @override
  $UpdateExpenseMutation rebuild(
    void Function($UpdateExpenseMutationBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $UpdateExpenseMutationBuilder toBuilder() =>
      $UpdateExpenseMutationBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $UpdateExpenseMutation &&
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
    return (newBuiltValueToStringHelper(r'$UpdateExpenseMutation')
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('expenseId', expenseId)
          ..add('expense', expense))
        .toString();
  }
}

class $UpdateExpenseMutationBuilder
    implements
        Builder<$UpdateExpenseMutation, $UpdateExpenseMutationBuilder>,
        UpdateExpenseMutationBuilder {
  _$$UpdateExpenseMutation? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

  String? _groupId;
  String? get groupId => _$this._groupId;
  set groupId(covariant String? groupId) => _$this._groupId = groupId;

  String? _expenseId;
  String? get expenseId => _$this._expenseId;
  set expenseId(covariant String? expenseId) => _$this._expenseId = expenseId;

  UpdateExpenseRequestBuilder? _expense;
  UpdateExpenseRequestBuilder get expense =>
      _$this._expense ??= UpdateExpenseRequestBuilder();
  set expense(covariant UpdateExpenseRequestBuilder? expense) =>
      _$this._expense = expense;

  $UpdateExpenseMutationBuilder() {
    $UpdateExpenseMutation._defaults(this);
  }

  $UpdateExpenseMutationBuilder get _$this {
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
  void replace(covariant $UpdateExpenseMutation other) {
    _$v = other as _$$UpdateExpenseMutation;
  }

  @override
  void update(void Function($UpdateExpenseMutationBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $UpdateExpenseMutation build() => _build();

  _$$UpdateExpenseMutation _build() {
    _$$UpdateExpenseMutation _$result;
    try {
      _$result =
          _$v ??
          _$$UpdateExpenseMutation._(
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'$UpdateExpenseMutation',
              'id',
            ),
            groupId: BuiltValueNullFieldError.checkNotNull(
              groupId,
              r'$UpdateExpenseMutation',
              'groupId',
            ),
            expenseId: BuiltValueNullFieldError.checkNotNull(
              expenseId,
              r'$UpdateExpenseMutation',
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
          r'$UpdateExpenseMutation',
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
