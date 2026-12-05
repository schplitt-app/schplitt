// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'legal_links_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$LegalLinksResponse extends LegalLinksResponse {
  @override
  final String? privacyPolicyUrl;
  @override
  final String? legalNoticeUrl;

  factory _$LegalLinksResponse([
    void Function(LegalLinksResponseBuilder)? updates,
  ]) => (LegalLinksResponseBuilder()..update(updates))._build();

  _$LegalLinksResponse._({this.privacyPolicyUrl, this.legalNoticeUrl})
    : super._();
  @override
  LegalLinksResponse rebuild(
    void Function(LegalLinksResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  LegalLinksResponseBuilder toBuilder() =>
      LegalLinksResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is LegalLinksResponse &&
        privacyPolicyUrl == other.privacyPolicyUrl &&
        legalNoticeUrl == other.legalNoticeUrl;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, privacyPolicyUrl.hashCode);
    _$hash = $jc(_$hash, legalNoticeUrl.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'LegalLinksResponse')
          ..add('privacyPolicyUrl', privacyPolicyUrl)
          ..add('legalNoticeUrl', legalNoticeUrl))
        .toString();
  }
}

class LegalLinksResponseBuilder
    implements Builder<LegalLinksResponse, LegalLinksResponseBuilder> {
  _$LegalLinksResponse? _$v;

  String? _privacyPolicyUrl;
  String? get privacyPolicyUrl => _$this._privacyPolicyUrl;
  set privacyPolicyUrl(String? privacyPolicyUrl) =>
      _$this._privacyPolicyUrl = privacyPolicyUrl;

  String? _legalNoticeUrl;
  String? get legalNoticeUrl => _$this._legalNoticeUrl;
  set legalNoticeUrl(String? legalNoticeUrl) =>
      _$this._legalNoticeUrl = legalNoticeUrl;

  LegalLinksResponseBuilder() {
    LegalLinksResponse._defaults(this);
  }

  LegalLinksResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _privacyPolicyUrl = $v.privacyPolicyUrl;
      _legalNoticeUrl = $v.legalNoticeUrl;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(LegalLinksResponse other) {
    _$v = other as _$LegalLinksResponse;
  }

  @override
  void update(void Function(LegalLinksResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  LegalLinksResponse build() => _build();

  _$LegalLinksResponse _build() {
    final _$result =
        _$v ??
        _$LegalLinksResponse._(
          privacyPolicyUrl: privacyPolicyUrl,
          legalNoticeUrl: legalNoticeUrl,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
