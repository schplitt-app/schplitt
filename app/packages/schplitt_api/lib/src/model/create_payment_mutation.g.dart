// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_payment_mutation.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class CreatePaymentMutationBuilder {
  void replace(CreatePaymentMutation other);
  void update(void Function(CreatePaymentMutationBuilder) updates);
  String? get id;
  set id(String? id);

  String? get groupId;
  set groupId(String? groupId);

  String? get paymentId;
  set paymentId(String? paymentId);

  CreatePaymentRequestBuilder get payment;
  set payment(CreatePaymentRequestBuilder? payment);
}

class _$$CreatePaymentMutation extends $CreatePaymentMutation {
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String paymentId;
  @override
  final CreatePaymentRequest payment;

  factory _$$CreatePaymentMutation([
    void Function($CreatePaymentMutationBuilder)? updates,
  ]) => ($CreatePaymentMutationBuilder()..update(updates))._build();

  _$$CreatePaymentMutation._({
    required this.id,
    required this.groupId,
    required this.paymentId,
    required this.payment,
  }) : super._();
  @override
  $CreatePaymentMutation rebuild(
    void Function($CreatePaymentMutationBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $CreatePaymentMutationBuilder toBuilder() =>
      $CreatePaymentMutationBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $CreatePaymentMutation &&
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
    return (newBuiltValueToStringHelper(r'$CreatePaymentMutation')
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('paymentId', paymentId)
          ..add('payment', payment))
        .toString();
  }
}

class $CreatePaymentMutationBuilder
    implements
        Builder<$CreatePaymentMutation, $CreatePaymentMutationBuilder>,
        CreatePaymentMutationBuilder {
  _$$CreatePaymentMutation? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

  String? _groupId;
  String? get groupId => _$this._groupId;
  set groupId(covariant String? groupId) => _$this._groupId = groupId;

  String? _paymentId;
  String? get paymentId => _$this._paymentId;
  set paymentId(covariant String? paymentId) => _$this._paymentId = paymentId;

  CreatePaymentRequestBuilder? _payment;
  CreatePaymentRequestBuilder get payment =>
      _$this._payment ??= CreatePaymentRequestBuilder();
  set payment(covariant CreatePaymentRequestBuilder? payment) =>
      _$this._payment = payment;

  $CreatePaymentMutationBuilder() {
    $CreatePaymentMutation._defaults(this);
  }

  $CreatePaymentMutationBuilder get _$this {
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
  void replace(covariant $CreatePaymentMutation other) {
    _$v = other as _$$CreatePaymentMutation;
  }

  @override
  void update(void Function($CreatePaymentMutationBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $CreatePaymentMutation build() => _build();

  _$$CreatePaymentMutation _build() {
    _$$CreatePaymentMutation _$result;
    try {
      _$result =
          _$v ??
          _$$CreatePaymentMutation._(
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'$CreatePaymentMutation',
              'id',
            ),
            groupId: BuiltValueNullFieldError.checkNotNull(
              groupId,
              r'$CreatePaymentMutation',
              'groupId',
            ),
            paymentId: BuiltValueNullFieldError.checkNotNull(
              paymentId,
              r'$CreatePaymentMutation',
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
          r'$CreatePaymentMutation',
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
