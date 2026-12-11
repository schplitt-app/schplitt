// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_me_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$UpdateMeRequest extends UpdateMeRequest {
  @override
  final String? displayName;
  @override
  final String? defaultCurrency;
  @override
  final PaymentDetailsRequest? paymentDetails;

  factory _$UpdateMeRequest([void Function(UpdateMeRequestBuilder)? updates]) =>
      (UpdateMeRequestBuilder()..update(updates))._build();

  _$UpdateMeRequest._({
    this.displayName,
    this.defaultCurrency,
    this.paymentDetails,
  }) : super._();
  @override
  UpdateMeRequest rebuild(void Function(UpdateMeRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  UpdateMeRequestBuilder toBuilder() => UpdateMeRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is UpdateMeRequest &&
        displayName == other.displayName &&
        defaultCurrency == other.defaultCurrency &&
        paymentDetails == other.paymentDetails;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, displayName.hashCode);
    _$hash = $jc(_$hash, defaultCurrency.hashCode);
    _$hash = $jc(_$hash, paymentDetails.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'UpdateMeRequest')
          ..add('displayName', displayName)
          ..add('defaultCurrency', defaultCurrency)
          ..add('paymentDetails', paymentDetails))
        .toString();
  }
}

class UpdateMeRequestBuilder
    implements Builder<UpdateMeRequest, UpdateMeRequestBuilder> {
  _$UpdateMeRequest? _$v;

  String? _displayName;
  String? get displayName => _$this._displayName;
  set displayName(String? displayName) => _$this._displayName = displayName;

  String? _defaultCurrency;
  String? get defaultCurrency => _$this._defaultCurrency;
  set defaultCurrency(String? defaultCurrency) =>
      _$this._defaultCurrency = defaultCurrency;

  PaymentDetailsRequestBuilder? _paymentDetails;
  PaymentDetailsRequestBuilder get paymentDetails =>
      _$this._paymentDetails ??= PaymentDetailsRequestBuilder();
  set paymentDetails(PaymentDetailsRequestBuilder? paymentDetails) =>
      _$this._paymentDetails = paymentDetails;

  UpdateMeRequestBuilder() {
    UpdateMeRequest._defaults(this);
  }

  UpdateMeRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _displayName = $v.displayName;
      _defaultCurrency = $v.defaultCurrency;
      _paymentDetails = $v.paymentDetails?.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(UpdateMeRequest other) {
    _$v = other as _$UpdateMeRequest;
  }

  @override
  void update(void Function(UpdateMeRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  UpdateMeRequest build() => _build();

  _$UpdateMeRequest _build() {
    _$UpdateMeRequest _$result;
    try {
      _$result =
          _$v ??
          _$UpdateMeRequest._(
            displayName: displayName,
            defaultCurrency: defaultCurrency,
            paymentDetails: _paymentDetails?.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'paymentDetails';
        _paymentDetails?.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'UpdateMeRequest',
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
