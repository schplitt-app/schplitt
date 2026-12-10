// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'receipt_limits_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ReceiptLimitsResponse extends ReceiptLimitsResponse {
  @override
  final int maxBytes;
  @override
  final int maxPerExpense;
  @override
  final int? uploadsPerHour;

  factory _$ReceiptLimitsResponse([
    void Function(ReceiptLimitsResponseBuilder)? updates,
  ]) => (ReceiptLimitsResponseBuilder()..update(updates))._build();

  _$ReceiptLimitsResponse._({
    required this.maxBytes,
    required this.maxPerExpense,
    this.uploadsPerHour,
  }) : super._();
  @override
  ReceiptLimitsResponse rebuild(
    void Function(ReceiptLimitsResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  ReceiptLimitsResponseBuilder toBuilder() =>
      ReceiptLimitsResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ReceiptLimitsResponse &&
        maxBytes == other.maxBytes &&
        maxPerExpense == other.maxPerExpense &&
        uploadsPerHour == other.uploadsPerHour;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, maxBytes.hashCode);
    _$hash = $jc(_$hash, maxPerExpense.hashCode);
    _$hash = $jc(_$hash, uploadsPerHour.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ReceiptLimitsResponse')
          ..add('maxBytes', maxBytes)
          ..add('maxPerExpense', maxPerExpense)
          ..add('uploadsPerHour', uploadsPerHour))
        .toString();
  }
}

class ReceiptLimitsResponseBuilder
    implements Builder<ReceiptLimitsResponse, ReceiptLimitsResponseBuilder> {
  _$ReceiptLimitsResponse? _$v;

  int? _maxBytes;
  int? get maxBytes => _$this._maxBytes;
  set maxBytes(int? maxBytes) => _$this._maxBytes = maxBytes;

  int? _maxPerExpense;
  int? get maxPerExpense => _$this._maxPerExpense;
  set maxPerExpense(int? maxPerExpense) =>
      _$this._maxPerExpense = maxPerExpense;

  int? _uploadsPerHour;
  int? get uploadsPerHour => _$this._uploadsPerHour;
  set uploadsPerHour(int? uploadsPerHour) =>
      _$this._uploadsPerHour = uploadsPerHour;

  ReceiptLimitsResponseBuilder() {
    ReceiptLimitsResponse._defaults(this);
  }

  ReceiptLimitsResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _maxBytes = $v.maxBytes;
      _maxPerExpense = $v.maxPerExpense;
      _uploadsPerHour = $v.uploadsPerHour;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ReceiptLimitsResponse other) {
    _$v = other as _$ReceiptLimitsResponse;
  }

  @override
  void update(void Function(ReceiptLimitsResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ReceiptLimitsResponse build() => _build();

  _$ReceiptLimitsResponse _build() {
    final _$result =
        _$v ??
        _$ReceiptLimitsResponse._(
          maxBytes: BuiltValueNullFieldError.checkNotNull(
            maxBytes,
            r'ReceiptLimitsResponse',
            'maxBytes',
          ),
          maxPerExpense: BuiltValueNullFieldError.checkNotNull(
            maxPerExpense,
            r'ReceiptLimitsResponse',
            'maxPerExpense',
          ),
          uploadsPerHour: uploadsPerHour,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
