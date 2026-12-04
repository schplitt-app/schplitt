// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reminders_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$RemindersResponse extends RemindersResponse {
  @override
  final BuiltList<ReminderResponse> reminders;

  factory _$RemindersResponse([
    void Function(RemindersResponseBuilder)? updates,
  ]) => (RemindersResponseBuilder()..update(updates))._build();

  _$RemindersResponse._({required this.reminders}) : super._();
  @override
  RemindersResponse rebuild(void Function(RemindersResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  RemindersResponseBuilder toBuilder() =>
      RemindersResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is RemindersResponse && reminders == other.reminders;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, reminders.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(
      r'RemindersResponse',
    )..add('reminders', reminders)).toString();
  }
}

class RemindersResponseBuilder
    implements Builder<RemindersResponse, RemindersResponseBuilder> {
  _$RemindersResponse? _$v;

  ListBuilder<ReminderResponse>? _reminders;
  ListBuilder<ReminderResponse> get reminders =>
      _$this._reminders ??= ListBuilder<ReminderResponse>();
  set reminders(ListBuilder<ReminderResponse>? reminders) =>
      _$this._reminders = reminders;

  RemindersResponseBuilder() {
    RemindersResponse._defaults(this);
  }

  RemindersResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _reminders = $v.reminders.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(RemindersResponse other) {
    _$v = other as _$RemindersResponse;
  }

  @override
  void update(void Function(RemindersResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  RemindersResponse build() => _build();

  _$RemindersResponse _build() {
    _$RemindersResponse _$result;
    try {
      _$result = _$v ?? _$RemindersResponse._(reminders: reminders.build());
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'reminders';
        reminders.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'RemindersResponse',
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
