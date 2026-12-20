// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'linked_account_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$LinkedAccountResponse extends LinkedAccountResponse {
  @override
  final String provider;
  @override
  final String name;
  @override
  final bool linked;
  @override
  final String? account;
  @override
  final bool canUnlink;
  @override
  final BuiltMap<String, String> linkParameters;
  @override
  final BuiltMap<String, String> unlinkParameters;

  factory _$LinkedAccountResponse([
    void Function(LinkedAccountResponseBuilder)? updates,
  ]) => (LinkedAccountResponseBuilder()..update(updates))._build();

  _$LinkedAccountResponse._({
    required this.provider,
    required this.name,
    required this.linked,
    this.account,
    required this.canUnlink,
    required this.linkParameters,
    required this.unlinkParameters,
  }) : super._();
  @override
  LinkedAccountResponse rebuild(
    void Function(LinkedAccountResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  LinkedAccountResponseBuilder toBuilder() =>
      LinkedAccountResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is LinkedAccountResponse &&
        provider == other.provider &&
        name == other.name &&
        linked == other.linked &&
        account == other.account &&
        canUnlink == other.canUnlink &&
        linkParameters == other.linkParameters &&
        unlinkParameters == other.unlinkParameters;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, provider.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, linked.hashCode);
    _$hash = $jc(_$hash, account.hashCode);
    _$hash = $jc(_$hash, canUnlink.hashCode);
    _$hash = $jc(_$hash, linkParameters.hashCode);
    _$hash = $jc(_$hash, unlinkParameters.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'LinkedAccountResponse')
          ..add('provider', provider)
          ..add('name', name)
          ..add('linked', linked)
          ..add('account', account)
          ..add('canUnlink', canUnlink)
          ..add('linkParameters', linkParameters)
          ..add('unlinkParameters', unlinkParameters))
        .toString();
  }
}

class LinkedAccountResponseBuilder
    implements Builder<LinkedAccountResponse, LinkedAccountResponseBuilder> {
  _$LinkedAccountResponse? _$v;

  String? _provider;
  String? get provider => _$this._provider;
  set provider(String? provider) => _$this._provider = provider;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  bool? _linked;
  bool? get linked => _$this._linked;
  set linked(bool? linked) => _$this._linked = linked;

  String? _account;
  String? get account => _$this._account;
  set account(String? account) => _$this._account = account;

  bool? _canUnlink;
  bool? get canUnlink => _$this._canUnlink;
  set canUnlink(bool? canUnlink) => _$this._canUnlink = canUnlink;

  MapBuilder<String, String>? _linkParameters;
  MapBuilder<String, String> get linkParameters =>
      _$this._linkParameters ??= MapBuilder<String, String>();
  set linkParameters(MapBuilder<String, String>? linkParameters) =>
      _$this._linkParameters = linkParameters;

  MapBuilder<String, String>? _unlinkParameters;
  MapBuilder<String, String> get unlinkParameters =>
      _$this._unlinkParameters ??= MapBuilder<String, String>();
  set unlinkParameters(MapBuilder<String, String>? unlinkParameters) =>
      _$this._unlinkParameters = unlinkParameters;

  LinkedAccountResponseBuilder() {
    LinkedAccountResponse._defaults(this);
  }

  LinkedAccountResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _provider = $v.provider;
      _name = $v.name;
      _linked = $v.linked;
      _account = $v.account;
      _canUnlink = $v.canUnlink;
      _linkParameters = $v.linkParameters.toBuilder();
      _unlinkParameters = $v.unlinkParameters.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(LinkedAccountResponse other) {
    _$v = other as _$LinkedAccountResponse;
  }

  @override
  void update(void Function(LinkedAccountResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  LinkedAccountResponse build() => _build();

  _$LinkedAccountResponse _build() {
    _$LinkedAccountResponse _$result;
    try {
      _$result =
          _$v ??
          _$LinkedAccountResponse._(
            provider: BuiltValueNullFieldError.checkNotNull(
              provider,
              r'LinkedAccountResponse',
              'provider',
            ),
            name: BuiltValueNullFieldError.checkNotNull(
              name,
              r'LinkedAccountResponse',
              'name',
            ),
            linked: BuiltValueNullFieldError.checkNotNull(
              linked,
              r'LinkedAccountResponse',
              'linked',
            ),
            account: account,
            canUnlink: BuiltValueNullFieldError.checkNotNull(
              canUnlink,
              r'LinkedAccountResponse',
              'canUnlink',
            ),
            linkParameters: linkParameters.build(),
            unlinkParameters: unlinkParameters.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'linkParameters';
        linkParameters.build();
        _$failedField = 'unlinkParameters';
        unlinkParameters.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'LinkedAccountResponse',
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
