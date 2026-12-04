// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'group_notifications_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$GroupNotificationsResponse extends GroupNotificationsResponse {
  @override
  final bool muted;

  factory _$GroupNotificationsResponse([
    void Function(GroupNotificationsResponseBuilder)? updates,
  ]) => (GroupNotificationsResponseBuilder()..update(updates))._build();

  _$GroupNotificationsResponse._({required this.muted}) : super._();
  @override
  GroupNotificationsResponse rebuild(
    void Function(GroupNotificationsResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  GroupNotificationsResponseBuilder toBuilder() =>
      GroupNotificationsResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is GroupNotificationsResponse && muted == other.muted;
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
      r'GroupNotificationsResponse',
    )..add('muted', muted)).toString();
  }
}

class GroupNotificationsResponseBuilder
    implements
        Builder<GroupNotificationsResponse, GroupNotificationsResponseBuilder> {
  _$GroupNotificationsResponse? _$v;

  bool? _muted;
  bool? get muted => _$this._muted;
  set muted(bool? muted) => _$this._muted = muted;

  GroupNotificationsResponseBuilder() {
    GroupNotificationsResponse._defaults(this);
  }

  GroupNotificationsResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _muted = $v.muted;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(GroupNotificationsResponse other) {
    _$v = other as _$GroupNotificationsResponse;
  }

  @override
  void update(void Function(GroupNotificationsResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  GroupNotificationsResponse build() => _build();

  _$GroupNotificationsResponse _build() {
    final _$result =
        _$v ??
        _$GroupNotificationsResponse._(
          muted: BuiltValueNullFieldError.checkNotNull(
            muted,
            r'GroupNotificationsResponse',
            'muted',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
