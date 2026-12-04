// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'exchange_rate_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ExchangeRateResponse extends ExchangeRateResponse {
  @override
  final String from;
  @override
  final String to;
  @override
  final String rate;
  @override
  final Date publishedOn;

  factory _$ExchangeRateResponse([
    void Function(ExchangeRateResponseBuilder)? updates,
  ]) => (ExchangeRateResponseBuilder()..update(updates))._build();

  _$ExchangeRateResponse._({
    required this.from,
    required this.to,
    required this.rate,
    required this.publishedOn,
  }) : super._();
  @override
  ExchangeRateResponse rebuild(
    void Function(ExchangeRateResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  ExchangeRateResponseBuilder toBuilder() =>
      ExchangeRateResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ExchangeRateResponse &&
        from == other.from &&
        to == other.to &&
        rate == other.rate &&
        publishedOn == other.publishedOn;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, from.hashCode);
    _$hash = $jc(_$hash, to.hashCode);
    _$hash = $jc(_$hash, rate.hashCode);
    _$hash = $jc(_$hash, publishedOn.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ExchangeRateResponse')
          ..add('from', from)
          ..add('to', to)
          ..add('rate', rate)
          ..add('publishedOn', publishedOn))
        .toString();
  }
}

class ExchangeRateResponseBuilder
    implements Builder<ExchangeRateResponse, ExchangeRateResponseBuilder> {
  _$ExchangeRateResponse? _$v;

  String? _from;
  String? get from => _$this._from;
  set from(String? from) => _$this._from = from;

  String? _to;
  String? get to => _$this._to;
  set to(String? to) => _$this._to = to;

  String? _rate;
  String? get rate => _$this._rate;
  set rate(String? rate) => _$this._rate = rate;

  Date? _publishedOn;
  Date? get publishedOn => _$this._publishedOn;
  set publishedOn(Date? publishedOn) => _$this._publishedOn = publishedOn;

  ExchangeRateResponseBuilder() {
    ExchangeRateResponse._defaults(this);
  }

  ExchangeRateResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _from = $v.from;
      _to = $v.to;
      _rate = $v.rate;
      _publishedOn = $v.publishedOn;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ExchangeRateResponse other) {
    _$v = other as _$ExchangeRateResponse;
  }

  @override
  void update(void Function(ExchangeRateResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ExchangeRateResponse build() => _build();

  _$ExchangeRateResponse _build() {
    final _$result =
        _$v ??
        _$ExchangeRateResponse._(
          from: BuiltValueNullFieldError.checkNotNull(
            from,
            r'ExchangeRateResponse',
            'from',
          ),
          to: BuiltValueNullFieldError.checkNotNull(
            to,
            r'ExchangeRateResponse',
            'to',
          ),
          rate: BuiltValueNullFieldError.checkNotNull(
            rate,
            r'ExchangeRateResponse',
            'rate',
          ),
          publishedOn: BuiltValueNullFieldError.checkNotNull(
            publishedOn,
            r'ExchangeRateResponse',
            'publishedOn',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
