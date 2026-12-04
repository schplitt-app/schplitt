// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_notifications_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$DeviceNotificationsResponse extends DeviceNotificationsResponse {
  @override
  final bool newExpenses;
  @override
  final bool changedExpenses;
  @override
  final bool payments;
  @override
  final bool newMembers;
  @override
  final bool paymentReminders;

  factory _$DeviceNotificationsResponse([
    void Function(DeviceNotificationsResponseBuilder)? updates,
  ]) => (DeviceNotificationsResponseBuilder()..update(updates))._build();

  _$DeviceNotificationsResponse._({
    required this.newExpenses,
    required this.changedExpenses,
    required this.payments,
    required this.newMembers,
    required this.paymentReminders,
  }) : super._();
  @override
  DeviceNotificationsResponse rebuild(
    void Function(DeviceNotificationsResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  DeviceNotificationsResponseBuilder toBuilder() =>
      DeviceNotificationsResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is DeviceNotificationsResponse &&
        newExpenses == other.newExpenses &&
        changedExpenses == other.changedExpenses &&
        payments == other.payments &&
        newMembers == other.newMembers &&
        paymentReminders == other.paymentReminders;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, newExpenses.hashCode);
    _$hash = $jc(_$hash, changedExpenses.hashCode);
    _$hash = $jc(_$hash, payments.hashCode);
    _$hash = $jc(_$hash, newMembers.hashCode);
    _$hash = $jc(_$hash, paymentReminders.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'DeviceNotificationsResponse')
          ..add('newExpenses', newExpenses)
          ..add('changedExpenses', changedExpenses)
          ..add('payments', payments)
          ..add('newMembers', newMembers)
          ..add('paymentReminders', paymentReminders))
        .toString();
  }
}

class DeviceNotificationsResponseBuilder
    implements
        Builder<
          DeviceNotificationsResponse,
          DeviceNotificationsResponseBuilder
        > {
  _$DeviceNotificationsResponse? _$v;

  bool? _newExpenses;
  bool? get newExpenses => _$this._newExpenses;
  set newExpenses(bool? newExpenses) => _$this._newExpenses = newExpenses;

  bool? _changedExpenses;
  bool? get changedExpenses => _$this._changedExpenses;
  set changedExpenses(bool? changedExpenses) =>
      _$this._changedExpenses = changedExpenses;

  bool? _payments;
  bool? get payments => _$this._payments;
  set payments(bool? payments) => _$this._payments = payments;

  bool? _newMembers;
  bool? get newMembers => _$this._newMembers;
  set newMembers(bool? newMembers) => _$this._newMembers = newMembers;

  bool? _paymentReminders;
  bool? get paymentReminders => _$this._paymentReminders;
  set paymentReminders(bool? paymentReminders) =>
      _$this._paymentReminders = paymentReminders;

  DeviceNotificationsResponseBuilder() {
    DeviceNotificationsResponse._defaults(this);
  }

  DeviceNotificationsResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _newExpenses = $v.newExpenses;
      _changedExpenses = $v.changedExpenses;
      _payments = $v.payments;
      _newMembers = $v.newMembers;
      _paymentReminders = $v.paymentReminders;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(DeviceNotificationsResponse other) {
    _$v = other as _$DeviceNotificationsResponse;
  }

  @override
  void update(void Function(DeviceNotificationsResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  DeviceNotificationsResponse build() => _build();

  _$DeviceNotificationsResponse _build() {
    final _$result =
        _$v ??
        _$DeviceNotificationsResponse._(
          newExpenses: BuiltValueNullFieldError.checkNotNull(
            newExpenses,
            r'DeviceNotificationsResponse',
            'newExpenses',
          ),
          changedExpenses: BuiltValueNullFieldError.checkNotNull(
            changedExpenses,
            r'DeviceNotificationsResponse',
            'changedExpenses',
          ),
          payments: BuiltValueNullFieldError.checkNotNull(
            payments,
            r'DeviceNotificationsResponse',
            'payments',
          ),
          newMembers: BuiltValueNullFieldError.checkNotNull(
            newMembers,
            r'DeviceNotificationsResponse',
            'newMembers',
          ),
          paymentReminders: BuiltValueNullFieldError.checkNotNull(
            paymentReminders,
            r'DeviceNotificationsResponse',
            'paymentReminders',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
