// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'web_push_keys_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$WebPushKeysRequest extends WebPushKeysRequest {
  @override
  final String p256dh;
  @override
  final String auth;

  factory _$WebPushKeysRequest([
    void Function(WebPushKeysRequestBuilder)? updates,
  ]) => (WebPushKeysRequestBuilder()..update(updates))._build();

  _$WebPushKeysRequest._({required this.p256dh, required this.auth})
    : super._();
  @override
  WebPushKeysRequest rebuild(
    void Function(WebPushKeysRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  WebPushKeysRequestBuilder toBuilder() =>
      WebPushKeysRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is WebPushKeysRequest &&
        p256dh == other.p256dh &&
        auth == other.auth;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, p256dh.hashCode);
    _$hash = $jc(_$hash, auth.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'WebPushKeysRequest')
          ..add('p256dh', p256dh)
          ..add('auth', auth))
        .toString();
  }
}

class WebPushKeysRequestBuilder
    implements Builder<WebPushKeysRequest, WebPushKeysRequestBuilder> {
  _$WebPushKeysRequest? _$v;

  String? _p256dh;
  String? get p256dh => _$this._p256dh;
  set p256dh(String? p256dh) => _$this._p256dh = p256dh;

  String? _auth;
  String? get auth => _$this._auth;
  set auth(String? auth) => _$this._auth = auth;

  WebPushKeysRequestBuilder() {
    WebPushKeysRequest._defaults(this);
  }

  WebPushKeysRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _p256dh = $v.p256dh;
      _auth = $v.auth;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(WebPushKeysRequest other) {
    _$v = other as _$WebPushKeysRequest;
  }

  @override
  void update(void Function(WebPushKeysRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  WebPushKeysRequest build() => _build();

  _$WebPushKeysRequest _build() {
    final _$result =
        _$v ??
        _$WebPushKeysRequest._(
          p256dh: BuiltValueNullFieldError.checkNotNull(
            p256dh,
            r'WebPushKeysRequest',
            'p256dh',
          ),
          auth: BuiltValueNullFieldError.checkNotNull(
            auth,
            r'WebPushKeysRequest',
            'auth',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
