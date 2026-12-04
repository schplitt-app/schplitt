// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_deletion_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AccountDeletionResponse extends AccountDeletionResponse {
  @override
  final BuiltList<AffectedGroupResponse> deletedGroups;
  @override
  final BuiltList<AffectedGroupResponse> blockingGroups;
  @override
  final bool providerAccount;

  factory _$AccountDeletionResponse([
    void Function(AccountDeletionResponseBuilder)? updates,
  ]) => (AccountDeletionResponseBuilder()..update(updates))._build();

  _$AccountDeletionResponse._({
    required this.deletedGroups,
    required this.blockingGroups,
    required this.providerAccount,
  }) : super._();
  @override
  AccountDeletionResponse rebuild(
    void Function(AccountDeletionResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  AccountDeletionResponseBuilder toBuilder() =>
      AccountDeletionResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AccountDeletionResponse &&
        deletedGroups == other.deletedGroups &&
        blockingGroups == other.blockingGroups &&
        providerAccount == other.providerAccount;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, deletedGroups.hashCode);
    _$hash = $jc(_$hash, blockingGroups.hashCode);
    _$hash = $jc(_$hash, providerAccount.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AccountDeletionResponse')
          ..add('deletedGroups', deletedGroups)
          ..add('blockingGroups', blockingGroups)
          ..add('providerAccount', providerAccount))
        .toString();
  }
}

class AccountDeletionResponseBuilder
    implements
        Builder<AccountDeletionResponse, AccountDeletionResponseBuilder> {
  _$AccountDeletionResponse? _$v;

  ListBuilder<AffectedGroupResponse>? _deletedGroups;
  ListBuilder<AffectedGroupResponse> get deletedGroups =>
      _$this._deletedGroups ??= ListBuilder<AffectedGroupResponse>();
  set deletedGroups(ListBuilder<AffectedGroupResponse>? deletedGroups) =>
      _$this._deletedGroups = deletedGroups;

  ListBuilder<AffectedGroupResponse>? _blockingGroups;
  ListBuilder<AffectedGroupResponse> get blockingGroups =>
      _$this._blockingGroups ??= ListBuilder<AffectedGroupResponse>();
  set blockingGroups(ListBuilder<AffectedGroupResponse>? blockingGroups) =>
      _$this._blockingGroups = blockingGroups;

  bool? _providerAccount;
  bool? get providerAccount => _$this._providerAccount;
  set providerAccount(bool? providerAccount) =>
      _$this._providerAccount = providerAccount;

  AccountDeletionResponseBuilder() {
    AccountDeletionResponse._defaults(this);
  }

  AccountDeletionResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _deletedGroups = $v.deletedGroups.toBuilder();
      _blockingGroups = $v.blockingGroups.toBuilder();
      _providerAccount = $v.providerAccount;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AccountDeletionResponse other) {
    _$v = other as _$AccountDeletionResponse;
  }

  @override
  void update(void Function(AccountDeletionResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AccountDeletionResponse build() => _build();

  _$AccountDeletionResponse _build() {
    _$AccountDeletionResponse _$result;
    try {
      _$result =
          _$v ??
          _$AccountDeletionResponse._(
            deletedGroups: deletedGroups.build(),
            blockingGroups: blockingGroups.build(),
            providerAccount: BuiltValueNullFieldError.checkNotNull(
              providerAccount,
              r'AccountDeletionResponse',
              'providerAccount',
            ),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'deletedGroups';
        deletedGroups.build();
        _$failedField = 'blockingGroups';
        blockingGroups.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'AccountDeletionResponse',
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
