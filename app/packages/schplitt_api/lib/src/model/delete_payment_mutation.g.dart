// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delete_payment_mutation.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class DeletePaymentMutationBuilder {
  void replace(DeletePaymentMutation other);
  void update(void Function(DeletePaymentMutationBuilder) updates);
  String? get id;
  set id(String? id);

  String? get groupId;
  set groupId(String? groupId);

  String? get paymentId;
  set paymentId(String? paymentId);

  int? get version;
  set version(int? version);
}

class _$$DeletePaymentMutation extends $DeletePaymentMutation {
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String paymentId;
  @override
  final int version;

  factory _$$DeletePaymentMutation([
    void Function($DeletePaymentMutationBuilder)? updates,
  ]) => ($DeletePaymentMutationBuilder()..update(updates))._build();

  _$$DeletePaymentMutation._({
    required this.id,
    required this.groupId,
    required this.paymentId,
    required this.version,
  }) : super._();
  @override
  $DeletePaymentMutation rebuild(
    void Function($DeletePaymentMutationBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $DeletePaymentMutationBuilder toBuilder() =>
      $DeletePaymentMutationBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $DeletePaymentMutation &&
        id == other.id &&
        groupId == other.groupId &&
        paymentId == other.paymentId &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, paymentId.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'$DeletePaymentMutation')
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('paymentId', paymentId)
          ..add('version', version))
        .toString();
  }
}

class $DeletePaymentMutationBuilder
    implements
        Builder<$DeletePaymentMutation, $DeletePaymentMutationBuilder>,
        DeletePaymentMutationBuilder {
  _$$DeletePaymentMutation? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

  String? _groupId;
  String? get groupId => _$this._groupId;
  set groupId(covariant String? groupId) => _$this._groupId = groupId;

  String? _paymentId;
  String? get paymentId => _$this._paymentId;
  set paymentId(covariant String? paymentId) => _$this._paymentId = paymentId;

  int? _version;
  int? get version => _$this._version;
  set version(covariant int? version) => _$this._version = version;

  $DeletePaymentMutationBuilder() {
    $DeletePaymentMutation._defaults(this);
  }

  $DeletePaymentMutationBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _groupId = $v.groupId;
      _paymentId = $v.paymentId;
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant $DeletePaymentMutation other) {
    _$v = other as _$$DeletePaymentMutation;
  }

  @override
  void update(void Function($DeletePaymentMutationBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $DeletePaymentMutation build() => _build();

  _$$DeletePaymentMutation _build() {
    final _$result =
        _$v ??
        _$$DeletePaymentMutation._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'$DeletePaymentMutation',
            'id',
          ),
          groupId: BuiltValueNullFieldError.checkNotNull(
            groupId,
            r'$DeletePaymentMutation',
            'groupId',
          ),
          paymentId: BuiltValueNullFieldError.checkNotNull(
            paymentId,
            r'$DeletePaymentMutation',
            'paymentId',
          ),
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'$DeletePaymentMutation',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
