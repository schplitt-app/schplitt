// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_config_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$PushConfigResponse extends PushConfigResponse {
  @override
  final BuiltList<TransportDto> transports;
  @override
  final String vapidPublicKey;

  factory _$PushConfigResponse([
    void Function(PushConfigResponseBuilder)? updates,
  ]) => (PushConfigResponseBuilder()..update(updates))._build();

  _$PushConfigResponse._({
    required this.transports,
    required this.vapidPublicKey,
  }) : super._();
  @override
  PushConfigResponse rebuild(
    void Function(PushConfigResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  PushConfigResponseBuilder toBuilder() =>
      PushConfigResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is PushConfigResponse &&
        transports == other.transports &&
        vapidPublicKey == other.vapidPublicKey;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, transports.hashCode);
    _$hash = $jc(_$hash, vapidPublicKey.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'PushConfigResponse')
          ..add('transports', transports)
          ..add('vapidPublicKey', vapidPublicKey))
        .toString();
  }
}

class PushConfigResponseBuilder
    implements Builder<PushConfigResponse, PushConfigResponseBuilder> {
  _$PushConfigResponse? _$v;

  ListBuilder<TransportDto>? _transports;
  ListBuilder<TransportDto> get transports =>
      _$this._transports ??= ListBuilder<TransportDto>();
  set transports(ListBuilder<TransportDto>? transports) =>
      _$this._transports = transports;

  String? _vapidPublicKey;
  String? get vapidPublicKey => _$this._vapidPublicKey;
  set vapidPublicKey(String? vapidPublicKey) =>
      _$this._vapidPublicKey = vapidPublicKey;

  PushConfigResponseBuilder() {
    PushConfigResponse._defaults(this);
  }

  PushConfigResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _transports = $v.transports.toBuilder();
      _vapidPublicKey = $v.vapidPublicKey;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(PushConfigResponse other) {
    _$v = other as _$PushConfigResponse;
  }

  @override
  void update(void Function(PushConfigResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  PushConfigResponse build() => _build();

  _$PushConfigResponse _build() {
    _$PushConfigResponse _$result;
    try {
      _$result =
          _$v ??
          _$PushConfigResponse._(
            transports: transports.build(),
            vapidPublicKey: BuiltValueNullFieldError.checkNotNull(
              vapidPublicKey,
              r'PushConfigResponse',
              'vapidPublicKey',
            ),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'transports';
        transports.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'PushConfigResponse',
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
