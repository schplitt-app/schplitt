// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mutation_request_one_of2.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const MutationRequestOneOf2TypeEnum
_$mutationRequestOneOf2TypeEnum_deleteExpense =
    const MutationRequestOneOf2TypeEnum._('deleteExpense');

MutationRequestOneOf2TypeEnum _$mutationRequestOneOf2TypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'deleteExpense':
      return _$mutationRequestOneOf2TypeEnum_deleteExpense;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<MutationRequestOneOf2TypeEnum>
_$mutationRequestOneOf2TypeEnumValues = BuiltSet<MutationRequestOneOf2TypeEnum>(
  const <MutationRequestOneOf2TypeEnum>[
    _$mutationRequestOneOf2TypeEnum_deleteExpense,
  ],
);

Serializer<MutationRequestOneOf2TypeEnum>
_$mutationRequestOneOf2TypeEnumSerializer =
    _$MutationRequestOneOf2TypeEnumSerializer();

class _$MutationRequestOneOf2TypeEnumSerializer
    implements PrimitiveSerializer<MutationRequestOneOf2TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'deleteExpense': 'deleteExpense',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'deleteExpense': 'deleteExpense',
  };

  @override
  final Iterable<Type> types = const <Type>[MutationRequestOneOf2TypeEnum];
  @override
  final String wireName = 'MutationRequestOneOf2TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf2TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  MutationRequestOneOf2TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => MutationRequestOneOf2TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$MutationRequestOneOf2 extends MutationRequestOneOf2 {
  @override
  final MutationRequestOneOf2TypeEnum type;
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String expenseId;
  @override
  final int version;

  factory _$MutationRequestOneOf2([
    void Function(MutationRequestOneOf2Builder)? updates,
  ]) => (MutationRequestOneOf2Builder()..update(updates))._build();

  _$MutationRequestOneOf2._({
    required this.type,
    required this.id,
    required this.groupId,
    required this.expenseId,
    required this.version,
  }) : super._();
  @override
  MutationRequestOneOf2 rebuild(
    void Function(MutationRequestOneOf2Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  MutationRequestOneOf2Builder toBuilder() =>
      MutationRequestOneOf2Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MutationRequestOneOf2 &&
        type == other.type &&
        id == other.id &&
        groupId == other.groupId &&
        expenseId == other.expenseId &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, expenseId.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'MutationRequestOneOf2')
          ..add('type', type)
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('expenseId', expenseId)
          ..add('version', version))
        .toString();
  }
}

class MutationRequestOneOf2Builder
    implements
        Builder<MutationRequestOneOf2, MutationRequestOneOf2Builder>,
        DeleteExpenseMutationBuilder {
  _$MutationRequestOneOf2? _$v;

  MutationRequestOneOf2TypeEnum? _type;
  MutationRequestOneOf2TypeEnum? get type => _$this._type;
  set type(covariant MutationRequestOneOf2TypeEnum? type) =>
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

  int? _version;
  int? get version => _$this._version;
  set version(covariant int? version) => _$this._version = version;

  MutationRequestOneOf2Builder() {
    MutationRequestOneOf2._defaults(this);
  }

  MutationRequestOneOf2Builder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _id = $v.id;
      _groupId = $v.groupId;
      _expenseId = $v.expenseId;
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant MutationRequestOneOf2 other) {
    _$v = other as _$MutationRequestOneOf2;
  }

  @override
  void update(void Function(MutationRequestOneOf2Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MutationRequestOneOf2 build() => _build();

  _$MutationRequestOneOf2 _build() {
    final _$result =
        _$v ??
        _$MutationRequestOneOf2._(
          type: BuiltValueNullFieldError.checkNotNull(
            type,
            r'MutationRequestOneOf2',
            'type',
          ),
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'MutationRequestOneOf2',
            'id',
          ),
          groupId: BuiltValueNullFieldError.checkNotNull(
            groupId,
            r'MutationRequestOneOf2',
            'groupId',
          ),
          expenseId: BuiltValueNullFieldError.checkNotNull(
            expenseId,
            r'MutationRequestOneOf2',
            'expenseId',
          ),
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'MutationRequestOneOf2',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
