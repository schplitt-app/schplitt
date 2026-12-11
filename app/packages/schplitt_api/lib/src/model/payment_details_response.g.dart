// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_details_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$PaymentDetailsResponse extends PaymentDetailsResponse {
  @override
  final String? paypalMe;
  @override
  final String? paypalMeLink;
  @override
  final String? iban;
  @override
  final String? accountHolder;
  @override
  final String? wero;

  factory _$PaymentDetailsResponse([
    void Function(PaymentDetailsResponseBuilder)? updates,
  ]) => (PaymentDetailsResponseBuilder()..update(updates))._build();

  _$PaymentDetailsResponse._({
    this.paypalMe,
    this.paypalMeLink,
    this.iban,
    this.accountHolder,
    this.wero,
  }) : super._();
  @override
  PaymentDetailsResponse rebuild(
    void Function(PaymentDetailsResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  PaymentDetailsResponseBuilder toBuilder() =>
      PaymentDetailsResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is PaymentDetailsResponse &&
        paypalMe == other.paypalMe &&
        paypalMeLink == other.paypalMeLink &&
        iban == other.iban &&
        accountHolder == other.accountHolder &&
        wero == other.wero;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, paypalMe.hashCode);
    _$hash = $jc(_$hash, paypalMeLink.hashCode);
    _$hash = $jc(_$hash, iban.hashCode);
    _$hash = $jc(_$hash, accountHolder.hashCode);
    _$hash = $jc(_$hash, wero.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'PaymentDetailsResponse')
          ..add('paypalMe', paypalMe)
          ..add('paypalMeLink', paypalMeLink)
          ..add('iban', iban)
          ..add('accountHolder', accountHolder)
          ..add('wero', wero))
        .toString();
  }
}

class PaymentDetailsResponseBuilder
    implements Builder<PaymentDetailsResponse, PaymentDetailsResponseBuilder> {
  _$PaymentDetailsResponse? _$v;

  String? _paypalMe;
  String? get paypalMe => _$this._paypalMe;
  set paypalMe(String? paypalMe) => _$this._paypalMe = paypalMe;

  String? _paypalMeLink;
  String? get paypalMeLink => _$this._paypalMeLink;
  set paypalMeLink(String? paypalMeLink) => _$this._paypalMeLink = paypalMeLink;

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

  PaymentDetailsResponseBuilder() {
    PaymentDetailsResponse._defaults(this);
  }

  PaymentDetailsResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _paypalMe = $v.paypalMe;
      _paypalMeLink = $v.paypalMeLink;
      _iban = $v.iban;
      _accountHolder = $v.accountHolder;
      _wero = $v.wero;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(PaymentDetailsResponse other) {
    _$v = other as _$PaymentDetailsResponse;
  }

  @override
  void update(void Function(PaymentDetailsResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  PaymentDetailsResponse build() => _build();

  _$PaymentDetailsResponse _build() {
    final _$result =
        _$v ??
        _$PaymentDetailsResponse._(
          paypalMe: paypalMe,
          paypalMeLink: paypalMeLink,
          iban: iban,
          accountHolder: accountHolder,
          wero: wero,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
