// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_group_notifications_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$UpdateGroupNotificationsRequest
    extends UpdateGroupNotificationsRequest {
  @override
  final bool muted;

  factory _$UpdateGroupNotificationsRequest([
    void Function(UpdateGroupNotificationsRequestBuilder)? updates,
  ]) => (UpdateGroupNotificationsRequestBuilder()..update(updates))._build();

  _$UpdateGroupNotificationsRequest._({required this.muted}) : super._();
  @override
  UpdateGroupNotificationsRequest rebuild(
    void Function(UpdateGroupNotificationsRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  UpdateGroupNotificationsRequestBuilder toBuilder() =>
      UpdateGroupNotificationsRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is UpdateGroupNotificationsRequest && muted == other.muted;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, muted.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(
      r'UpdateGroupNotificationsRequest',
    )..add('muted', muted)).toString();
  }
}

class UpdateGroupNotificationsRequestBuilder
    implements
        Builder<
          UpdateGroupNotificationsRequest,
          UpdateGroupNotificationsRequestBuilder
        > {
  _$UpdateGroupNotificationsRequest? _$v;

  bool? _muted;
  bool? get muted => _$this._muted;
  set muted(bool? muted) => _$this._muted = muted;

  UpdateGroupNotificationsRequestBuilder() {
    UpdateGroupNotificationsRequest._defaults(this);
  }

  UpdateGroupNotificationsRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _muted = $v.muted;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(UpdateGroupNotificationsRequest other) {
    _$v = other as _$UpdateGroupNotificationsRequest;
  }

  @override
  void update(void Function(UpdateGroupNotificationsRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  UpdateGroupNotificationsRequest build() => _build();

  _$UpdateGroupNotificationsRequest _build() {
    final _$result =
        _$v ??
        _$UpdateGroupNotificationsRequest._(
          muted: BuiltValueNullFieldError.checkNotNull(
            muted,
            r'UpdateGroupNotificationsRequest',
            'muted',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
