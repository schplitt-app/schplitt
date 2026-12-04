// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'share_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ShareRequest extends ShareRequest {
  @override
  final String memberId;
  @override
  final int? value;

  factory _$ShareRequest([void Function(ShareRequestBuilder)? updates]) =>
      (ShareRequestBuilder()..update(updates))._build();

  _$ShareRequest._({required this.memberId, this.value}) : super._();
  @override
  ShareRequest rebuild(void Function(ShareRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ShareRequestBuilder toBuilder() => ShareRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ShareRequest &&
        memberId == other.memberId &&
        value == other.value;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, memberId.hashCode);
    _$hash = $jc(_$hash, value.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ShareRequest')
          ..add('memberId', memberId)
          ..add('value', value))
        .toString();
  }
}

class ShareRequestBuilder
    implements Builder<ShareRequest, ShareRequestBuilder> {
  _$ShareRequest? _$v;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(String? memberId) => _$this._memberId = memberId;

  int? _value;
  int? get value => _$this._value;
  set value(int? value) => _$this._value = value;

  ShareRequestBuilder() {
    ShareRequest._defaults(this);
  }

  ShareRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _memberId = $v.memberId;
      _value = $v.value;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ShareRequest other) {
    _$v = other as _$ShareRequest;
  }

  @override
  void update(void Function(ShareRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ShareRequest build() => _build();

  _$ShareRequest _build() {
    final _$result =
        _$v ??
        _$ShareRequest._(
          memberId: BuiltValueNullFieldError.checkNotNull(
            memberId,
            r'ShareRequest',
            'memberId',
          ),
          value: value,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
