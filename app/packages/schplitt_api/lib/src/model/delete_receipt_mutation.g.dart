// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delete_receipt_mutation.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class DeleteReceiptMutationBuilder {
  void replace(DeleteReceiptMutation other);
  void update(void Function(DeleteReceiptMutationBuilder) updates);
  String? get id;
  set id(String? id);

  String? get groupId;
  set groupId(String? groupId);

  String? get expenseId;
  set expenseId(String? expenseId);

  String? get receiptId;
  set receiptId(String? receiptId);

  int? get version;
  set version(int? version);
}

class _$$DeleteReceiptMutation extends $DeleteReceiptMutation {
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

  factory _$$DeleteReceiptMutation([
    void Function($DeleteReceiptMutationBuilder)? updates,
  ]) => ($DeleteReceiptMutationBuilder()..update(updates))._build();

  _$$DeleteReceiptMutation._({
    required this.id,
    required this.groupId,
    required this.expenseId,
    required this.receiptId,
    required this.version,
  }) : super._();
  @override
  $DeleteReceiptMutation rebuild(
    void Function($DeleteReceiptMutationBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $DeleteReceiptMutationBuilder toBuilder() =>
      $DeleteReceiptMutationBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $DeleteReceiptMutation &&
        id == other.id &&
        groupId == other.groupId &&
        expenseId == other.expenseId &&
        receiptId == other.receiptId &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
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
    return (newBuiltValueToStringHelper(r'$DeleteReceiptMutation')
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('expenseId', expenseId)
          ..add('receiptId', receiptId)
          ..add('version', version))
        .toString();
  }
}

class $DeleteReceiptMutationBuilder
    implements
        Builder<$DeleteReceiptMutation, $DeleteReceiptMutationBuilder>,
        DeleteReceiptMutationBuilder {
  _$$DeleteReceiptMutation? _$v;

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

  $DeleteReceiptMutationBuilder() {
    $DeleteReceiptMutation._defaults(this);
  }

  $DeleteReceiptMutationBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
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
  void replace(covariant $DeleteReceiptMutation other) {
    _$v = other as _$$DeleteReceiptMutation;
  }

  @override
  void update(void Function($DeleteReceiptMutationBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $DeleteReceiptMutation build() => _build();

  _$$DeleteReceiptMutation _build() {
    final _$result =
        _$v ??
        _$$DeleteReceiptMutation._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'$DeleteReceiptMutation',
            'id',
          ),
          groupId: BuiltValueNullFieldError.checkNotNull(
            groupId,
            r'$DeleteReceiptMutation',
            'groupId',
          ),
          expenseId: BuiltValueNullFieldError.checkNotNull(
            expenseId,
            r'$DeleteReceiptMutation',
            'expenseId',
          ),
          receiptId: BuiltValueNullFieldError.checkNotNull(
            receiptId,
            r'$DeleteReceiptMutation',
            'receiptId',
          ),
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'$DeleteReceiptMutation',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
