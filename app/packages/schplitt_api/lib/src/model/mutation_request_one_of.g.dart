// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mutation_request_one_of.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const MutationRequestOneOfTypeEnum
_$mutationRequestOneOfTypeEnum_createExpense =
    const MutationRequestOneOfTypeEnum._('createExpense');

MutationRequestOneOfTypeEnum _$mutationRequestOneOfTypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'createExpense':
      return _$mutationRequestOneOfTypeEnum_createExpense;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<MutationRequestOneOfTypeEnum>
_$mutationRequestOneOfTypeEnumValues = BuiltSet<MutationRequestOneOfTypeEnum>(
  const <MutationRequestOneOfTypeEnum>[
    _$mutationRequestOneOfTypeEnum_createExpense,
  ],
);

Serializer<MutationRequestOneOfTypeEnum>
_$mutationRequestOneOfTypeEnumSerializer =
    _$MutationRequestOneOfTypeEnumSerializer();

class _$MutationRequestOneOfTypeEnumSerializer
    implements PrimitiveSerializer<MutationRequestOneOfTypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'createExpense': 'createExpense',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'createExpense': 'createExpense',
  };

  @override
  final Iterable<Type> types = const <Type>[MutationRequestOneOfTypeEnum];
  @override
  final String wireName = 'MutationRequestOneOfTypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOfTypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  MutationRequestOneOfTypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => MutationRequestOneOfTypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$MutationRequestOneOf extends MutationRequestOneOf {
  @override
  final MutationRequestOneOfTypeEnum type;
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String expenseId;
  @override
  final CreateExpenseRequest expense;

  factory _$MutationRequestOneOf([
    void Function(MutationRequestOneOfBuilder)? updates,
  ]) => (MutationRequestOneOfBuilder()..update(updates))._build();

  _$MutationRequestOneOf._({
    required this.type,
    required this.id,
    required this.groupId,
    required this.expenseId,
    required this.expense,
  }) : super._();
  @override
  MutationRequestOneOf rebuild(
    void Function(MutationRequestOneOfBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  MutationRequestOneOfBuilder toBuilder() =>
      MutationRequestOneOfBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MutationRequestOneOf &&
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
    return (newBuiltValueToStringHelper(r'MutationRequestOneOf')
          ..add('type', type)
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('expenseId', expenseId)
          ..add('expense', expense))
        .toString();
  }
}

class MutationRequestOneOfBuilder
    implements
        Builder<MutationRequestOneOf, MutationRequestOneOfBuilder>,
        CreateExpenseMutationBuilder {
  _$MutationRequestOneOf? _$v;

  MutationRequestOneOfTypeEnum? _type;
  MutationRequestOneOfTypeEnum? get type => _$this._type;
  set type(covariant MutationRequestOneOfTypeEnum? type) => _$this._type = type;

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

  MutationRequestOneOfBuilder() {
    MutationRequestOneOf._defaults(this);
  }

  MutationRequestOneOfBuilder get _$this {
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
  void replace(covariant MutationRequestOneOf other) {
    _$v = other as _$MutationRequestOneOf;
  }

  @override
  void update(void Function(MutationRequestOneOfBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MutationRequestOneOf build() => _build();

  _$MutationRequestOneOf _build() {
    _$MutationRequestOneOf _$result;
    try {
      _$result =
          _$v ??
          _$MutationRequestOneOf._(
            type: BuiltValueNullFieldError.checkNotNull(
              type,
              r'MutationRequestOneOf',
              'type',
            ),
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'MutationRequestOneOf',
              'id',
            ),
            groupId: BuiltValueNullFieldError.checkNotNull(
              groupId,
              r'MutationRequestOneOf',
              'groupId',
            ),
            expenseId: BuiltValueNullFieldError.checkNotNull(
              expenseId,
              r'MutationRequestOneOf',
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
          r'MutationRequestOneOf',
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
