// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pending_account_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$PendingAccountResponse extends PendingAccountResponse {
  @override
  final String id;
  @override
  final String displayName;
  @override
  final String? email;
  @override
  final DateTime registeredAt;

  factory _$PendingAccountResponse([
    void Function(PendingAccountResponseBuilder)? updates,
  ]) => (PendingAccountResponseBuilder()..update(updates))._build();

  _$PendingAccountResponse._({
    required this.id,
    required this.displayName,
    this.email,
    required this.registeredAt,
  }) : super._();
  @override
  PendingAccountResponse rebuild(
    void Function(PendingAccountResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  PendingAccountResponseBuilder toBuilder() =>
      PendingAccountResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is PendingAccountResponse &&
        id == other.id &&
        displayName == other.displayName &&
        email == other.email &&
        registeredAt == other.registeredAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, displayName.hashCode);
    _$hash = $jc(_$hash, email.hashCode);
    _$hash = $jc(_$hash, registeredAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'PendingAccountResponse')
          ..add('id', id)
          ..add('displayName', displayName)
          ..add('email', email)
          ..add('registeredAt', registeredAt))
        .toString();
  }
}

class PendingAccountResponseBuilder
    implements Builder<PendingAccountResponse, PendingAccountResponseBuilder> {
  _$PendingAccountResponse? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _displayName;
  String? get displayName => _$this._displayName;
  set displayName(String? displayName) => _$this._displayName = displayName;

  String? _email;
  String? get email => _$this._email;
  set email(String? email) => _$this._email = email;

  DateTime? _registeredAt;
  DateTime? get registeredAt => _$this._registeredAt;
  set registeredAt(DateTime? registeredAt) =>
      _$this._registeredAt = registeredAt;

  PendingAccountResponseBuilder() {
    PendingAccountResponse._defaults(this);
  }

  PendingAccountResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _displayName = $v.displayName;
      _email = $v.email;
      _registeredAt = $v.registeredAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(PendingAccountResponse other) {
    _$v = other as _$PendingAccountResponse;
  }

  @override
  void update(void Function(PendingAccountResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  PendingAccountResponse build() => _build();

  _$PendingAccountResponse _build() {
    final _$result =
        _$v ??
        _$PendingAccountResponse._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'PendingAccountResponse',
            'id',
          ),
          displayName: BuiltValueNullFieldError.checkNotNull(
            displayName,
            r'PendingAccountResponse',
            'displayName',
          ),
          email: email,
          registeredAt: BuiltValueNullFieldError.checkNotNull(
            registeredAt,
            r'PendingAccountResponse',
            'registeredAt',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
