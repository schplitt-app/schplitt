// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_page_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$PaymentPageResponse extends PaymentPageResponse {
  @override
  final BuiltList<PaymentResponse> payments;
  @override
  final String? nextCursor;

  factory _$PaymentPageResponse([
    void Function(PaymentPageResponseBuilder)? updates,
  ]) => (PaymentPageResponseBuilder()..update(updates))._build();

  _$PaymentPageResponse._({required this.payments, this.nextCursor})
    : super._();
  @override
  PaymentPageResponse rebuild(
    void Function(PaymentPageResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  PaymentPageResponseBuilder toBuilder() =>
      PaymentPageResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is PaymentPageResponse &&
        payments == other.payments &&
        nextCursor == other.nextCursor;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, payments.hashCode);
    _$hash = $jc(_$hash, nextCursor.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'PaymentPageResponse')
          ..add('payments', payments)
          ..add('nextCursor', nextCursor))
        .toString();
  }
}

class PaymentPageResponseBuilder
    implements Builder<PaymentPageResponse, PaymentPageResponseBuilder> {
  _$PaymentPageResponse? _$v;

  ListBuilder<PaymentResponse>? _payments;
  ListBuilder<PaymentResponse> get payments =>
      _$this._payments ??= ListBuilder<PaymentResponse>();
  set payments(ListBuilder<PaymentResponse>? payments) =>
      _$this._payments = payments;

  String? _nextCursor;
  String? get nextCursor => _$this._nextCursor;
  set nextCursor(String? nextCursor) => _$this._nextCursor = nextCursor;

  PaymentPageResponseBuilder() {
    PaymentPageResponse._defaults(this);
  }

  PaymentPageResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _payments = $v.payments.toBuilder();
      _nextCursor = $v.nextCursor;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(PaymentPageResponse other) {
    _$v = other as _$PaymentPageResponse;
  }

  @override
  void update(void Function(PaymentPageResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  PaymentPageResponse build() => _build();

  _$PaymentPageResponse _build() {
    _$PaymentPageResponse _$result;
    try {
      _$result =
          _$v ??
          _$PaymentPageResponse._(
            payments: payments.build(),
            nextCursor: nextCursor,
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'payments';
        payments.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'PaymentPageResponse',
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
