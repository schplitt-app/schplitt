// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mutation_request_one_of10.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const MutationRequestOneOf10TypeEnum
_$mutationRequestOneOf10TypeEnum_deleteReceipt =
    const MutationRequestOneOf10TypeEnum._('deleteReceipt');

MutationRequestOneOf10TypeEnum _$mutationRequestOneOf10TypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'deleteReceipt':
      return _$mutationRequestOneOf10TypeEnum_deleteReceipt;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<MutationRequestOneOf10TypeEnum>
_$mutationRequestOneOf10TypeEnumValues =
    BuiltSet<MutationRequestOneOf10TypeEnum>(
      const <MutationRequestOneOf10TypeEnum>[
        _$mutationRequestOneOf10TypeEnum_deleteReceipt,
      ],
    );

Serializer<MutationRequestOneOf10TypeEnum>
_$mutationRequestOneOf10TypeEnumSerializer =
    _$MutationRequestOneOf10TypeEnumSerializer();

class _$MutationRequestOneOf10TypeEnumSerializer
    implements PrimitiveSerializer<MutationRequestOneOf10TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'deleteReceipt': 'deleteReceipt',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'deleteReceipt': 'deleteReceipt',
  };

  @override
  final Iterable<Type> types = const <Type>[MutationRequestOneOf10TypeEnum];
  @override
  final String wireName = 'MutationRequestOneOf10TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf10TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  MutationRequestOneOf10TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => MutationRequestOneOf10TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$MutationRequestOneOf10 extends MutationRequestOneOf10 {
  @override
  final MutationRequestOneOf10TypeEnum type;
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String expenseId;
  @override
  final String receiptId;
  @override
  final int version;

  factory _$MutationRequestOneOf10([
    void Function(MutationRequestOneOf10Builder)? updates,
  ]) => (MutationRequestOneOf10Builder()..update(updates))._build();

  _$MutationRequestOneOf10._({
    required this.type,
    required this.id,
    required this.groupId,
    required this.expenseId,
    required this.receiptId,
    required this.version,
  }) : super._();
  @override
  MutationRequestOneOf10 rebuild(
    void Function(MutationRequestOneOf10Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  MutationRequestOneOf10Builder toBuilder() =>
      MutationRequestOneOf10Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MutationRequestOneOf10 &&
        type == other.type &&
        id == other.id &&
        groupId == other.groupId &&
        expenseId == other.expenseId &&
        receiptId == other.receiptId &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, expenseId.hashCode);
    _$hash = $jc(_$hash, receiptId.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'MutationRequestOneOf10')
          ..add('type', type)
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('expenseId', expenseId)
          ..add('receiptId', receiptId)
          ..add('version', version))
        .toString();
  }
}

class MutationRequestOneOf10Builder
    implements
        Builder<MutationRequestOneOf10, MutationRequestOneOf10Builder>,
        DeleteReceiptMutationBuilder {
  _$MutationRequestOneOf10? _$v;

  MutationRequestOneOf10TypeEnum? _type;
  MutationRequestOneOf10TypeEnum? get type => _$this._type;
  set type(covariant MutationRequestOneOf10TypeEnum? type) =>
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

  String? _receiptId;
  String? get receiptId => _$this._receiptId;
  set receiptId(covariant String? receiptId) => _$this._receiptId = receiptId;

  int? _version;
  int? get version => _$this._version;
  set version(covariant int? version) => _$this._version = version;

  MutationRequestOneOf10Builder() {
    MutationRequestOneOf10._defaults(this);
  }

  MutationRequestOneOf10Builder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _id = $v.id;
      _groupId = $v.groupId;
      _expenseId = $v.expenseId;
      _receiptId = $v.receiptId;
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant MutationRequestOneOf10 other) {
    _$v = other as _$MutationRequestOneOf10;
  }

  @override
  void update(void Function(MutationRequestOneOf10Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MutationRequestOneOf10 build() => _build();

  _$MutationRequestOneOf10 _build() {
    final _$result =
        _$v ??
        _$MutationRequestOneOf10._(
          type: BuiltValueNullFieldError.checkNotNull(
            type,
            r'MutationRequestOneOf10',
            'type',
          ),
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'MutationRequestOneOf10',
            'id',
          ),
          groupId: BuiltValueNullFieldError.checkNotNull(
            groupId,
            r'MutationRequestOneOf10',
            'groupId',
          ),
          expenseId: BuiltValueNullFieldError.checkNotNull(
            expenseId,
            r'MutationRequestOneOf10',
            'expenseId',
          ),
          receiptId: BuiltValueNullFieldError.checkNotNull(
            receiptId,
            r'MutationRequestOneOf10',
            'receiptId',
          ),
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'MutationRequestOneOf10',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
