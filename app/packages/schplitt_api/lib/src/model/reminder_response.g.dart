// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reminder_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ReminderResponse extends ReminderResponse {
  @override
  final String memberId;
  @override
  final DateTime sentAt;

  factory _$ReminderResponse([
    void Function(ReminderResponseBuilder)? updates,
  ]) => (ReminderResponseBuilder()..update(updates))._build();

  _$ReminderResponse._({required this.memberId, required this.sentAt})
    : super._();
  @override
  ReminderResponse rebuild(void Function(ReminderResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ReminderResponseBuilder toBuilder() =>
      ReminderResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ReminderResponse &&
        memberId == other.memberId &&
        sentAt == other.sentAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, memberId.hashCode);
    _$hash = $jc(_$hash, sentAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ReminderResponse')
          ..add('memberId', memberId)
          ..add('sentAt', sentAt))
        .toString();
  }
}

class ReminderResponseBuilder
    implements Builder<ReminderResponse, ReminderResponseBuilder> {
  _$ReminderResponse? _$v;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(String? memberId) => _$this._memberId = memberId;

  DateTime? _sentAt;
  DateTime? get sentAt => _$this._sentAt;
  set sentAt(DateTime? sentAt) => _$this._sentAt = sentAt;

  ReminderResponseBuilder() {
    ReminderResponse._defaults(this);
  }

  ReminderResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _memberId = $v.memberId;
      _sentAt = $v.sentAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ReminderResponse other) {
    _$v = other as _$ReminderResponse;
  }

  @override
  void update(void Function(ReminderResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ReminderResponse build() => _build();

  _$ReminderResponse _build() {
    final _$result =
        _$v ??
        _$ReminderResponse._(
          memberId: BuiltValueNullFieldError.checkNotNull(
            memberId,
            r'ReminderResponse',
            'memberId',
          ),
          sentAt: BuiltValueNullFieldError.checkNotNull(
            sentAt,
            r'ReminderResponse',
            'sentAt',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
