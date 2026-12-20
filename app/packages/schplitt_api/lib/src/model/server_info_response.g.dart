// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'server_info_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ServerInfoResponse extends ServerInfoResponse {
  @override
  final String version;

  factory _$ServerInfoResponse([
    void Function(ServerInfoResponseBuilder)? updates,
  ]) => (ServerInfoResponseBuilder()..update(updates))._build();

  _$ServerInfoResponse._({required this.version}) : super._();
  @override
  ServerInfoResponse rebuild(
    void Function(ServerInfoResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  ServerInfoResponseBuilder toBuilder() =>
      ServerInfoResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ServerInfoResponse && version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(
      r'ServerInfoResponse',
    )..add('version', version)).toString();
  }
}

class ServerInfoResponseBuilder
    implements Builder<ServerInfoResponse, ServerInfoResponseBuilder> {
  _$ServerInfoResponse? _$v;

  String? _version;
  String? get version => _$this._version;
  set version(String? version) => _$this._version = version;

  ServerInfoResponseBuilder() {
    ServerInfoResponse._defaults(this);
  }

  ServerInfoResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ServerInfoResponse other) {
    _$v = other as _$ServerInfoResponse;
  }

  @override
  void update(void Function(ServerInfoResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ServerInfoResponse build() => _build();

  _$ServerInfoResponse _build() {
    final _$result =
        _$v ??
        _$ServerInfoResponse._(
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'ServerInfoResponse',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
