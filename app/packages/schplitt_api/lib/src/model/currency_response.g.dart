// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'currency_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CurrencyResponse extends CurrencyResponse {
  @override
  final String code;
  @override
  final int minorUnits;

  factory _$CurrencyResponse([
    void Function(CurrencyResponseBuilder)? updates,
  ]) => (CurrencyResponseBuilder()..update(updates))._build();

  _$CurrencyResponse._({required this.code, required this.minorUnits})
    : super._();
  @override
  CurrencyResponse rebuild(void Function(CurrencyResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  CurrencyResponseBuilder toBuilder() =>
      CurrencyResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CurrencyResponse &&
        code == other.code &&
        minorUnits == other.minorUnits;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, code.hashCode);
    _$hash = $jc(_$hash, minorUnits.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CurrencyResponse')
          ..add('code', code)
          ..add('minorUnits', minorUnits))
        .toString();
  }
}

class CurrencyResponseBuilder
    implements Builder<CurrencyResponse, CurrencyResponseBuilder> {
  _$CurrencyResponse? _$v;

  String? _code;
  String? get code => _$this._code;
  set code(String? code) => _$this._code = code;

  int? _minorUnits;
  int? get minorUnits => _$this._minorUnits;
  set minorUnits(int? minorUnits) => _$this._minorUnits = minorUnits;

  CurrencyResponseBuilder() {
    CurrencyResponse._defaults(this);
  }

  CurrencyResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _code = $v.code;
      _minorUnits = $v.minorUnits;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CurrencyResponse other) {
    _$v = other as _$CurrencyResponse;
  }

  @override
  void update(void Function(CurrencyResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CurrencyResponse build() => _build();

  _$CurrencyResponse _build() {
    final _$result =
        _$v ??
        _$CurrencyResponse._(
          code: BuiltValueNullFieldError.checkNotNull(
            code,
            r'CurrencyResponse',
            'code',
          ),
          minorUnits: BuiltValueNullFieldError.checkNotNull(
            minorUnits,
            r'CurrencyResponse',
            'minorUnits',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
