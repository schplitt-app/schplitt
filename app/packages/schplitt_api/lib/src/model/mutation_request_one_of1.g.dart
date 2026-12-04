// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mutation_request_one_of1.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const MutationRequestOneOf1TypeEnum
_$mutationRequestOneOf1TypeEnum_updateExpense =
    const MutationRequestOneOf1TypeEnum._('updateExpense');

MutationRequestOneOf1TypeEnum _$mutationRequestOneOf1TypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'updateExpense':
      return _$mutationRequestOneOf1TypeEnum_updateExpense;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<MutationRequestOneOf1TypeEnum>
_$mutationRequestOneOf1TypeEnumValues = BuiltSet<MutationRequestOneOf1TypeEnum>(
  const <MutationRequestOneOf1TypeEnum>[
    _$mutationRequestOneOf1TypeEnum_updateExpense,
  ],
);

Serializer<MutationRequestOneOf1TypeEnum>
_$mutationRequestOneOf1TypeEnumSerializer =
    _$MutationRequestOneOf1TypeEnumSerializer();

class _$MutationRequestOneOf1TypeEnumSerializer
    implements PrimitiveSerializer<MutationRequestOneOf1TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'updateExpense': 'updateExpense',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'updateExpense': 'updateExpense',
  };

  @override
  final Iterable<Type> types = const <Type>[MutationRequestOneOf1TypeEnum];
  @override
  final String wireName = 'MutationRequestOneOf1TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf1TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  MutationRequestOneOf1TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => MutationRequestOneOf1TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$MutationRequestOneOf1 extends MutationRequestOneOf1 {
  @override
  final MutationRequestOneOf1TypeEnum type;
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String expenseId;
  @override
  final UpdateExpenseRequest expense;

  factory _$MutationRequestOneOf1([
    void Function(MutationRequestOneOf1Builder)? updates,
  ]) => (MutationRequestOneOf1Builder()..update(updates))._build();

  _$MutationRequestOneOf1._({
    required this.type,
    required this.id,
    required this.groupId,
    required this.expenseId,
    required this.expense,
  }) : super._();
  @override
  MutationRequestOneOf1 rebuild(
    void Function(MutationRequestOneOf1Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  MutationRequestOneOf1Builder toBuilder() =>
      MutationRequestOneOf1Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MutationRequestOneOf1 &&
        type == other.type &&
        id == other.id &&
        groupId == other.groupId &&
        expenseId == other.expenseId &&
        expense == other.expense;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, expenseId.hashCode);
    _$hash = $jc(_$hash, expense.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'MutationRequestOneOf1')
          ..add('type', type)
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('expenseId', expenseId)
          ..add('expense', expense))
        .toString();
  }
}

class MutationRequestOneOf1Builder
    implements
        Builder<MutationRequestOneOf1, MutationRequestOneOf1Builder>,
        UpdateExpenseMutationBuilder {
  _$MutationRequestOneOf1? _$v;

  MutationRequestOneOf1TypeEnum? _type;
  MutationRequestOneOf1TypeEnum? get type => _$this._type;
  set type(covariant MutationRequestOneOf1TypeEnum? type) =>
      _$this._type = type;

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

  MutationRequestOneOf1Builder() {
    MutationRequestOneOf1._defaults(this);
  }

  MutationRequestOneOf1Builder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _id = $v.id;
      _groupId = $v.groupId;
      _expenseId = $v.expenseId;
      _expense = $v.expense.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant MutationRequestOneOf1 other) {
    _$v = other as _$MutationRequestOneOf1;
  }

  @override
  void update(void Function(MutationRequestOneOf1Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MutationRequestOneOf1 build() => _build();

  _$MutationRequestOneOf1 _build() {
    _$MutationRequestOneOf1 _$result;
    try {
      _$result =
          _$v ??
          _$MutationRequestOneOf1._(
            type: BuiltValueNullFieldError.checkNotNull(
              type,
              r'MutationRequestOneOf1',
              'type',
            ),
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'MutationRequestOneOf1',
              'id',
            ),
            groupId: BuiltValueNullFieldError.checkNotNull(
              groupId,
              r'MutationRequestOneOf1',
              'groupId',
            ),
            expenseId: BuiltValueNullFieldError.checkNotNull(
              expenseId,
              r'MutationRequestOneOf1',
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
          r'MutationRequestOneOf1',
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
