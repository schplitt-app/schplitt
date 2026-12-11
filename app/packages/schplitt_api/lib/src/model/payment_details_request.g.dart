// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_details_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$PaymentDetailsRequest extends PaymentDetailsRequest {
  @override
  final String? paypalMe;
  @override
  final String? iban;
  @override
  final String? accountHolder;
  @override
  final String? wero;

  factory _$PaymentDetailsRequest([
    void Function(PaymentDetailsRequestBuilder)? updates,
  ]) => (PaymentDetailsRequestBuilder()..update(updates))._build();

  _$PaymentDetailsRequest._({
    this.paypalMe,
    this.iban,
    this.accountHolder,
    this.wero,
  }) : super._();
  @override
  PaymentDetailsRequest rebuild(
    void Function(PaymentDetailsRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  PaymentDetailsRequestBuilder toBuilder() =>
      PaymentDetailsRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is PaymentDetailsRequest &&
        paypalMe == other.paypalMe &&
        iban == other.iban &&
        accountHolder == other.accountHolder &&
        wero == other.wero;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, paypalMe.hashCode);
    _$hash = $jc(_$hash, iban.hashCode);
    _$hash = $jc(_$hash, accountHolder.hashCode);
    _$hash = $jc(_$hash, wero.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'PaymentDetailsRequest')
          ..add('paypalMe', paypalMe)
          ..add('iban', iban)
          ..add('accountHolder', accountHolder)
          ..add('wero', wero))
        .toString();
  }
}

class PaymentDetailsRequestBuilder
    implements Builder<PaymentDetailsRequest, PaymentDetailsRequestBuilder> {
  _$PaymentDetailsRequest? _$v;

  String? _paypalMe;
  String? get paypalMe => _$this._paypalMe;
  set paypalMe(String? paypalMe) => _$this._paypalMe = paypalMe;

  String? _iban;
  String? get iban => _$this._iban;
  set iban(String? iban) => _$this._iban = iban;

  String? _accountHolder;
  String? get accountHolder => _$this._accountHolder;
  set accountHolder(String? accountHolder) =>
      _$this._accountHolder = accountHolder;

  String? _wero;
  String? get wero => _$this._wero;
  set wero(String? wero) => _$this._wero = wero;

  PaymentDetailsRequestBuilder() {
    PaymentDetailsRequest._defaults(this);
  }

  PaymentDetailsRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _paypalMe = $v.paypalMe;
      _iban = $v.iban;
      _accountHolder = $v.accountHolder;
      _wero = $v.wero;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(PaymentDetailsRequest other) {
    _$v = other as _$PaymentDetailsRequest;
  }

  @override
  void update(void Function(PaymentDetailsRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  PaymentDetailsRequest build() => _build();

  _$PaymentDetailsRequest _build() {
    final _$result =
        _$v ??
        _$PaymentDetailsRequest._(
          paypalMe: paypalMe,
          iban: iban,
          accountHolder: accountHolder,
          wero: wero,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
