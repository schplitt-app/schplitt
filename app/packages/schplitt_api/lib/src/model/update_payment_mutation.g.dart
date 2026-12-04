// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_payment_mutation.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class UpdatePaymentMutationBuilder {
  void replace(UpdatePaymentMutation other);
  void update(void Function(UpdatePaymentMutationBuilder) updates);
  String? get id;
  set id(String? id);

  String? get groupId;
  set groupId(String? groupId);

  String? get paymentId;
  set paymentId(String? paymentId);

  UpdatePaymentRequestBuilder get payment;
  set payment(UpdatePaymentRequestBuilder? payment);
}

class _$$UpdatePaymentMutation extends $UpdatePaymentMutation {
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String paymentId;
  @override
  final UpdatePaymentRequest payment;

  factory _$$UpdatePaymentMutation([
    void Function($UpdatePaymentMutationBuilder)? updates,
  ]) => ($UpdatePaymentMutationBuilder()..update(updates))._build();

  _$$UpdatePaymentMutation._({
    required this.id,
    required this.groupId,
    required this.paymentId,
    required this.payment,
  }) : super._();
  @override
  $UpdatePaymentMutation rebuild(
    void Function($UpdatePaymentMutationBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $UpdatePaymentMutationBuilder toBuilder() =>
      $UpdatePaymentMutationBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $UpdatePaymentMutation &&
        id == other.id &&
        groupId == other.groupId &&
        paymentId == other.paymentId &&
        payment == other.payment;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, paymentId.hashCode);
    _$hash = $jc(_$hash, payment.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'$UpdatePaymentMutation')
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('paymentId', paymentId)
          ..add('payment', payment))
        .toString();
  }
}

class $UpdatePaymentMutationBuilder
    implements
        Builder<$UpdatePaymentMutation, $UpdatePaymentMutationBuilder>,
        UpdatePaymentMutationBuilder {
  _$$UpdatePaymentMutation? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

  String? _groupId;
  String? get groupId => _$this._groupId;
  set groupId(covariant String? groupId) => _$this._groupId = groupId;

  String? _paymentId;
  String? get paymentId => _$this._paymentId;
  set paymentId(covariant String? paymentId) => _$this._paymentId = paymentId;

  UpdatePaymentRequestBuilder? _payment;
  UpdatePaymentRequestBuilder get payment =>
      _$this._payment ??= UpdatePaymentRequestBuilder();
  set payment(covariant UpdatePaymentRequestBuilder? payment) =>
      _$this._payment = payment;

  $UpdatePaymentMutationBuilder() {
    $UpdatePaymentMutation._defaults(this);
  }

  $UpdatePaymentMutationBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _groupId = $v.groupId;
      _paymentId = $v.paymentId;
      _payment = $v.payment.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant $UpdatePaymentMutation other) {
    _$v = other as _$$UpdatePaymentMutation;
  }

  @override
  void update(void Function($UpdatePaymentMutationBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $UpdatePaymentMutation build() => _build();

  _$$UpdatePaymentMutation _build() {
    _$$UpdatePaymentMutation _$result;
    try {
      _$result =
          _$v ??
          _$$UpdatePaymentMutation._(
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'$UpdatePaymentMutation',
              'id',
            ),
            groupId: BuiltValueNullFieldError.checkNotNull(
              groupId,
              r'$UpdatePaymentMutation',
              'groupId',
            ),
            paymentId: BuiltValueNullFieldError.checkNotNull(
              paymentId,
              r'$UpdatePaymentMutation',
              'paymentId',
            ),
            payment: payment.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'payment';
        payment.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'$UpdatePaymentMutation',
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
