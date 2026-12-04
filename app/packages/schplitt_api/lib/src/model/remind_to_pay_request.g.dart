// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'remind_to_pay_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$RemindToPayRequest extends RemindToPayRequest {
  @override
  final String? memberId;

  factory _$RemindToPayRequest([
    void Function(RemindToPayRequestBuilder)? updates,
  ]) => (RemindToPayRequestBuilder()..update(updates))._build();

  _$RemindToPayRequest._({this.memberId}) : super._();
  @override
  RemindToPayRequest rebuild(
    void Function(RemindToPayRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  RemindToPayRequestBuilder toBuilder() =>
      RemindToPayRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is RemindToPayRequest && memberId == other.memberId;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, memberId.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(
      r'RemindToPayRequest',
    )..add('memberId', memberId)).toString();
  }
}

class RemindToPayRequestBuilder
    implements Builder<RemindToPayRequest, RemindToPayRequestBuilder> {
  _$RemindToPayRequest? _$v;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(String? memberId) => _$this._memberId = memberId;

  RemindToPayRequestBuilder() {
    RemindToPayRequest._defaults(this);
  }

  RemindToPayRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _memberId = $v.memberId;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(RemindToPayRequest other) {
    _$v = other as _$RemindToPayRequest;
  }

  @override
  void update(void Function(RemindToPayRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  RemindToPayRequest build() => _build();

  _$RemindToPayRequest _build() {
    final _$result = _$v ?? _$RemindToPayRequest._(memberId: memberId);
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
