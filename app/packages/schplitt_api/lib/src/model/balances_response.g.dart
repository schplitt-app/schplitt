// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'balances_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$BalancesResponse extends BalancesResponse {
  @override
  final String currency;
  @override
  final BuiltList<BalanceResponse> balances;
  @override
  final BuiltList<TransferResponse> transfers;

  factory _$BalancesResponse([
    void Function(BalancesResponseBuilder)? updates,
  ]) => (BalancesResponseBuilder()..update(updates))._build();

  _$BalancesResponse._({
    required this.currency,
    required this.balances,
    required this.transfers,
  }) : super._();
  @override
  BalancesResponse rebuild(void Function(BalancesResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  BalancesResponseBuilder toBuilder() =>
      BalancesResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is BalancesResponse &&
        currency == other.currency &&
        balances == other.balances &&
        transfers == other.transfers;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, currency.hashCode);
    _$hash = $jc(_$hash, balances.hashCode);
    _$hash = $jc(_$hash, transfers.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'BalancesResponse')
          ..add('currency', currency)
          ..add('balances', balances)
          ..add('transfers', transfers))
        .toString();
  }
}

class BalancesResponseBuilder
    implements Builder<BalancesResponse, BalancesResponseBuilder> {
  _$BalancesResponse? _$v;

  String? _currency;
  String? get currency => _$this._currency;
  set currency(String? currency) => _$this._currency = currency;

  ListBuilder<BalanceResponse>? _balances;
  ListBuilder<BalanceResponse> get balances =>
      _$this._balances ??= ListBuilder<BalanceResponse>();
  set balances(ListBuilder<BalanceResponse>? balances) =>
      _$this._balances = balances;

  ListBuilder<TransferResponse>? _transfers;
  ListBuilder<TransferResponse> get transfers =>
      _$this._transfers ??= ListBuilder<TransferResponse>();
  set transfers(ListBuilder<TransferResponse>? transfers) =>
      _$this._transfers = transfers;

  BalancesResponseBuilder() {
    BalancesResponse._defaults(this);
  }

  BalancesResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _currency = $v.currency;
      _balances = $v.balances.toBuilder();
      _transfers = $v.transfers.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(BalancesResponse other) {
    _$v = other as _$BalancesResponse;
  }

  @override
  void update(void Function(BalancesResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  BalancesResponse build() => _build();

  _$BalancesResponse _build() {
    _$BalancesResponse _$result;
    try {
      _$result =
          _$v ??
          _$BalancesResponse._(
            currency: BuiltValueNullFieldError.checkNotNull(
              currency,
              r'BalancesResponse',
              'currency',
            ),
            balances: balances.build(),
            transfers: transfers.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'balances';
        balances.build();
        _$failedField = 'transfers';
        transfers.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'BalancesResponse',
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
