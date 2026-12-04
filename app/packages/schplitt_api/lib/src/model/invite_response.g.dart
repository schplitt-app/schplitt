// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'invite_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$InviteResponse extends InviteResponse {
  @override
  final String id;
  @override
  final String createdBy;
  @override
  final String? placeholderId;
  @override
  final int? maxUses;
  @override
  final int uses;
  @override
  final DateTime createdAt;
  @override
  final DateTime expiresAt;

  factory _$InviteResponse([void Function(InviteResponseBuilder)? updates]) =>
      (InviteResponseBuilder()..update(updates))._build();

  _$InviteResponse._({
    required this.id,
    required this.createdBy,
    this.placeholderId,
    this.maxUses,
    required this.uses,
    required this.createdAt,
    required this.expiresAt,
  }) : super._();
  @override
  InviteResponse rebuild(void Function(InviteResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  InviteResponseBuilder toBuilder() => InviteResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is InviteResponse &&
        id == other.id &&
        createdBy == other.createdBy &&
        placeholderId == other.placeholderId &&
        maxUses == other.maxUses &&
        uses == other.uses &&
        createdAt == other.createdAt &&
        expiresAt == other.expiresAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, createdBy.hashCode);
    _$hash = $jc(_$hash, placeholderId.hashCode);
    _$hash = $jc(_$hash, maxUses.hashCode);
    _$hash = $jc(_$hash, uses.hashCode);
    _$hash = $jc(_$hash, createdAt.hashCode);
    _$hash = $jc(_$hash, expiresAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'InviteResponse')
          ..add('id', id)
          ..add('createdBy', createdBy)
          ..add('placeholderId', placeholderId)
          ..add('maxUses', maxUses)
          ..add('uses', uses)
          ..add('createdAt', createdAt)
          ..add('expiresAt', expiresAt))
        .toString();
  }
}

class InviteResponseBuilder
    implements Builder<InviteResponse, InviteResponseBuilder> {
  _$InviteResponse? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _createdBy;
  String? get createdBy => _$this._createdBy;
  set createdBy(String? createdBy) => _$this._createdBy = createdBy;

  String? _placeholderId;
  String? get placeholderId => _$this._placeholderId;
  set placeholderId(String? placeholderId) =>
      _$this._placeholderId = placeholderId;

  int? _maxUses;
  int? get maxUses => _$this._maxUses;
  set maxUses(int? maxUses) => _$this._maxUses = maxUses;

  int? _uses;
  int? get uses => _$this._uses;
  set uses(int? uses) => _$this._uses = uses;

  DateTime? _createdAt;
  DateTime? get createdAt => _$this._createdAt;
  set createdAt(DateTime? createdAt) => _$this._createdAt = createdAt;

  DateTime? _expiresAt;
  DateTime? get expiresAt => _$this._expiresAt;
  set expiresAt(DateTime? expiresAt) => _$this._expiresAt = expiresAt;

  InviteResponseBuilder() {
    InviteResponse._defaults(this);
  }

  InviteResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _createdBy = $v.createdBy;
      _placeholderId = $v.placeholderId;
      _maxUses = $v.maxUses;
      _uses = $v.uses;
      _createdAt = $v.createdAt;
      _expiresAt = $v.expiresAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(InviteResponse other) {
    _$v = other as _$InviteResponse;
  }

  @override
  void update(void Function(InviteResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  InviteResponse build() => _build();

  _$InviteResponse _build() {
    final _$result =
        _$v ??
        _$InviteResponse._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'InviteResponse',
            'id',
          ),
          createdBy: BuiltValueNullFieldError.checkNotNull(
            createdBy,
            r'InviteResponse',
            'createdBy',
          ),
          placeholderId: placeholderId,
          maxUses: maxUses,
          uses: BuiltValueNullFieldError.checkNotNull(
            uses,
            r'InviteResponse',
            'uses',
          ),
          createdAt: BuiltValueNullFieldError.checkNotNull(
            createdAt,
            r'InviteResponse',
            'createdAt',
          ),
          expiresAt: BuiltValueNullFieldError.checkNotNull(
            expiresAt,
            r'InviteResponse',
            'expiresAt',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
