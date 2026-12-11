// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'me_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$MeResponse extends MeResponse {
  @override
  final String id;
  @override
  final String displayName;
  @override
  final String? email;
  @override
  final String locale;
  @override
  final String defaultCurrency;
  @override
  final bool approved;
  @override
  final bool admin;
  @override
  final PaymentDetailsResponse? paymentDetails;

  factory _$MeResponse([void Function(MeResponseBuilder)? updates]) =>
      (MeResponseBuilder()..update(updates))._build();

  _$MeResponse._({
    required this.id,
    required this.displayName,
    this.email,
    required this.locale,
    required this.defaultCurrency,
    required this.approved,
    required this.admin,
    this.paymentDetails,
  }) : super._();
  @override
  MeResponse rebuild(void Function(MeResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  MeResponseBuilder toBuilder() => MeResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MeResponse &&
        id == other.id &&
        displayName == other.displayName &&
        email == other.email &&
        locale == other.locale &&
        defaultCurrency == other.defaultCurrency &&
        approved == other.approved &&
        admin == other.admin &&
        paymentDetails == other.paymentDetails;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, displayName.hashCode);
    _$hash = $jc(_$hash, email.hashCode);
    _$hash = $jc(_$hash, locale.hashCode);
    _$hash = $jc(_$hash, defaultCurrency.hashCode);
    _$hash = $jc(_$hash, approved.hashCode);
    _$hash = $jc(_$hash, admin.hashCode);
    _$hash = $jc(_$hash, paymentDetails.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'MeResponse')
          ..add('id', id)
          ..add('displayName', displayName)
          ..add('email', email)
          ..add('locale', locale)
          ..add('defaultCurrency', defaultCurrency)
          ..add('approved', approved)
          ..add('admin', admin)
          ..add('paymentDetails', paymentDetails))
        .toString();
  }
}

class MeResponseBuilder implements Builder<MeResponse, MeResponseBuilder> {
  _$MeResponse? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _displayName;
  String? get displayName => _$this._displayName;
  set displayName(String? displayName) => _$this._displayName = displayName;

  String? _email;
  String? get email => _$this._email;
  set email(String? email) => _$this._email = email;

  String? _locale;
  String? get locale => _$this._locale;
  set locale(String? locale) => _$this._locale = locale;

  String? _defaultCurrency;
  String? get defaultCurrency => _$this._defaultCurrency;
  set defaultCurrency(String? defaultCurrency) =>
      _$this._defaultCurrency = defaultCurrency;

  bool? _approved;
  bool? get approved => _$this._approved;
  set approved(bool? approved) => _$this._approved = approved;

  bool? _admin;
  bool? get admin => _$this._admin;
  set admin(bool? admin) => _$this._admin = admin;

  PaymentDetailsResponseBuilder? _paymentDetails;
  PaymentDetailsResponseBuilder get paymentDetails =>
      _$this._paymentDetails ??= PaymentDetailsResponseBuilder();
  set paymentDetails(PaymentDetailsResponseBuilder? paymentDetails) =>
      _$this._paymentDetails = paymentDetails;

  MeResponseBuilder() {
    MeResponse._defaults(this);
  }

  MeResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _displayName = $v.displayName;
      _email = $v.email;
      _locale = $v.locale;
      _defaultCurrency = $v.defaultCurrency;
      _approved = $v.approved;
      _admin = $v.admin;
      _paymentDetails = $v.paymentDetails?.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(MeResponse other) {
    _$v = other as _$MeResponse;
  }

  @override
  void update(void Function(MeResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MeResponse build() => _build();

  _$MeResponse _build() {
    _$MeResponse _$result;
    try {
      _$result =
          _$v ??
          _$MeResponse._(
            id: BuiltValueNullFieldError.checkNotNull(id, r'MeResponse', 'id'),
            displayName: BuiltValueNullFieldError.checkNotNull(
              displayName,
              r'MeResponse',
              'displayName',
            ),
            email: email,
            locale: BuiltValueNullFieldError.checkNotNull(
              locale,
              r'MeResponse',
              'locale',
            ),
            defaultCurrency: BuiltValueNullFieldError.checkNotNull(
              defaultCurrency,
              r'MeResponse',
              'defaultCurrency',
            ),
            approved: BuiltValueNullFieldError.checkNotNull(
              approved,
              r'MeResponse',
              'approved',
            ),
            admin: BuiltValueNullFieldError.checkNotNull(
              admin,
              r'MeResponse',
              'admin',
            ),
            paymentDetails: _paymentDetails?.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'paymentDetails';
        _paymentDetails?.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'MeResponse',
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
