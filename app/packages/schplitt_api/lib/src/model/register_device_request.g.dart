// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'register_device_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$RegisterDeviceRequest extends RegisterDeviceRequest {
  @override
  final TransportDto transport;
  @override
  final String token;
  @override
  final WebPushKeysRequest? webPushKeys;

  factory _$RegisterDeviceRequest([
    void Function(RegisterDeviceRequestBuilder)? updates,
  ]) => (RegisterDeviceRequestBuilder()..update(updates))._build();

  _$RegisterDeviceRequest._({
    required this.transport,
    required this.token,
    this.webPushKeys,
  }) : super._();
  @override
  RegisterDeviceRequest rebuild(
    void Function(RegisterDeviceRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  RegisterDeviceRequestBuilder toBuilder() =>
      RegisterDeviceRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is RegisterDeviceRequest &&
        transport == other.transport &&
        token == other.token &&
        webPushKeys == other.webPushKeys;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, transport.hashCode);
    _$hash = $jc(_$hash, token.hashCode);
    _$hash = $jc(_$hash, webPushKeys.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'RegisterDeviceRequest')
          ..add('transport', transport)
          ..add('token', token)
          ..add('webPushKeys', webPushKeys))
        .toString();
  }
}

class RegisterDeviceRequestBuilder
    implements Builder<RegisterDeviceRequest, RegisterDeviceRequestBuilder> {
  _$RegisterDeviceRequest? _$v;

  TransportDto? _transport;
  TransportDto? get transport => _$this._transport;
  set transport(TransportDto? transport) => _$this._transport = transport;

  String? _token;
  String? get token => _$this._token;
  set token(String? token) => _$this._token = token;

  WebPushKeysRequestBuilder? _webPushKeys;
  WebPushKeysRequestBuilder get webPushKeys =>
      _$this._webPushKeys ??= WebPushKeysRequestBuilder();
  set webPushKeys(WebPushKeysRequestBuilder? webPushKeys) =>
      _$this._webPushKeys = webPushKeys;

  RegisterDeviceRequestBuilder() {
    RegisterDeviceRequest._defaults(this);
  }

  RegisterDeviceRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _transport = $v.transport;
      _token = $v.token;
      _webPushKeys = $v.webPushKeys?.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(RegisterDeviceRequest other) {
    _$v = other as _$RegisterDeviceRequest;
  }

  @override
  void update(void Function(RegisterDeviceRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  RegisterDeviceRequest build() => _build();

  _$RegisterDeviceRequest _build() {
    _$RegisterDeviceRequest _$result;
    try {
      _$result =
          _$v ??
          _$RegisterDeviceRequest._(
            transport: BuiltValueNullFieldError.checkNotNull(
              transport,
              r'RegisterDeviceRequest',
              'transport',
            ),
            token: BuiltValueNullFieldError.checkNotNull(
              token,
              r'RegisterDeviceRequest',
              'token',
            ),
            webPushKeys: _webPushKeys?.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'webPushKeys';
        _webPushKeys?.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'RegisterDeviceRequest',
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
