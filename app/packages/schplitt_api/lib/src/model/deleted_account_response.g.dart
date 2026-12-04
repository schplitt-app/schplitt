// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'deleted_account_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$DeletedAccountResponse extends DeletedAccountResponse {
  @override
  final bool providerAccount;

  factory _$DeletedAccountResponse([
    void Function(DeletedAccountResponseBuilder)? updates,
  ]) => (DeletedAccountResponseBuilder()..update(updates))._build();

  _$DeletedAccountResponse._({required this.providerAccount}) : super._();
  @override
  DeletedAccountResponse rebuild(
    void Function(DeletedAccountResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  DeletedAccountResponseBuilder toBuilder() =>
      DeletedAccountResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is DeletedAccountResponse &&
        providerAccount == other.providerAccount;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, providerAccount.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(
      r'DeletedAccountResponse',
    )..add('providerAccount', providerAccount)).toString();
  }
}

class DeletedAccountResponseBuilder
    implements Builder<DeletedAccountResponse, DeletedAccountResponseBuilder> {
  _$DeletedAccountResponse? _$v;

  bool? _providerAccount;
  bool? get providerAccount => _$this._providerAccount;
  set providerAccount(bool? providerAccount) =>
      _$this._providerAccount = providerAccount;

  DeletedAccountResponseBuilder() {
    DeletedAccountResponse._defaults(this);
  }

  DeletedAccountResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _providerAccount = $v.providerAccount;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(DeletedAccountResponse other) {
    _$v = other as _$DeletedAccountResponse;
  }

  @override
  void update(void Function(DeletedAccountResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  DeletedAccountResponse build() => _build();

  _$DeletedAccountResponse _build() {
    final _$result =
        _$v ??
        _$DeletedAccountResponse._(
          providerAccount: BuiltValueNullFieldError.checkNotNull(
            providerAccount,
            r'DeletedAccountResponse',
            'providerAccount',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
