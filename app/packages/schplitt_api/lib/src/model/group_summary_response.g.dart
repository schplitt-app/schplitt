// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'group_summary_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$GroupSummaryResponse extends GroupSummaryResponse {
  @override
  final String id;
  @override
  final String name;
  @override
  final String baseCurrency;
  @override
  final MemberRole role;
  @override
  final int? balance;
  @override
  final int version;

  factory _$GroupSummaryResponse([
    void Function(GroupSummaryResponseBuilder)? updates,
  ]) => (GroupSummaryResponseBuilder()..update(updates))._build();

  _$GroupSummaryResponse._({
    required this.id,
    required this.name,
    required this.baseCurrency,
    required this.role,
    this.balance,
    required this.version,
  }) : super._();
  @override
  GroupSummaryResponse rebuild(
    void Function(GroupSummaryResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  GroupSummaryResponseBuilder toBuilder() =>
      GroupSummaryResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is GroupSummaryResponse &&
        id == other.id &&
        name == other.name &&
        baseCurrency == other.baseCurrency &&
        role == other.role &&
        balance == other.balance &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, baseCurrency.hashCode);
    _$hash = $jc(_$hash, role.hashCode);
    _$hash = $jc(_$hash, balance.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'GroupSummaryResponse')
          ..add('id', id)
          ..add('name', name)
          ..add('baseCurrency', baseCurrency)
          ..add('role', role)
          ..add('balance', balance)
          ..add('version', version))
        .toString();
  }
}

class GroupSummaryResponseBuilder
    implements Builder<GroupSummaryResponse, GroupSummaryResponseBuilder> {
  _$GroupSummaryResponse? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  String? _baseCurrency;
  String? get baseCurrency => _$this._baseCurrency;
  set baseCurrency(String? baseCurrency) => _$this._baseCurrency = baseCurrency;

  MemberRole? _role;
  MemberRole? get role => _$this._role;
  set role(MemberRole? role) => _$this._role = role;

  int? _balance;
  int? get balance => _$this._balance;
  set balance(int? balance) => _$this._balance = balance;

  int? _version;
  int? get version => _$this._version;
  set version(int? version) => _$this._version = version;

  GroupSummaryResponseBuilder() {
    GroupSummaryResponse._defaults(this);
  }

  GroupSummaryResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _name = $v.name;
      _baseCurrency = $v.baseCurrency;
      _role = $v.role;
      _balance = $v.balance;
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(GroupSummaryResponse other) {
    _$v = other as _$GroupSummaryResponse;
  }

  @override
  void update(void Function(GroupSummaryResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  GroupSummaryResponse build() => _build();

  _$GroupSummaryResponse _build() {
    final _$result =
        _$v ??
        _$GroupSummaryResponse._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'GroupSummaryResponse',
            'id',
          ),
          name: BuiltValueNullFieldError.checkNotNull(
            name,
            r'GroupSummaryResponse',
            'name',
          ),
          baseCurrency: BuiltValueNullFieldError.checkNotNull(
            baseCurrency,
            r'GroupSummaryResponse',
            'baseCurrency',
          ),
          role: BuiltValueNullFieldError.checkNotNull(
            role,
            r'GroupSummaryResponse',
            'role',
          ),
          balance: balance,
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'GroupSummaryResponse',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
