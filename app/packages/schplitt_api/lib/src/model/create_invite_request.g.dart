// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_invite_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CreateInviteRequest extends CreateInviteRequest {
  @override
  final int? expiresInHours;
  @override
  final int? maxUses;
  @override
  final String? placeholderId;

  factory _$CreateInviteRequest([
    void Function(CreateInviteRequestBuilder)? updates,
  ]) => (CreateInviteRequestBuilder()..update(updates))._build();

  _$CreateInviteRequest._({
    this.expiresInHours,
    this.maxUses,
    this.placeholderId,
  }) : super._();
  @override
  CreateInviteRequest rebuild(
    void Function(CreateInviteRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  CreateInviteRequestBuilder toBuilder() =>
      CreateInviteRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CreateInviteRequest &&
        expiresInHours == other.expiresInHours &&
        maxUses == other.maxUses &&
        placeholderId == other.placeholderId;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, expiresInHours.hashCode);
    _$hash = $jc(_$hash, maxUses.hashCode);
    _$hash = $jc(_$hash, placeholderId.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CreateInviteRequest')
          ..add('expiresInHours', expiresInHours)
          ..add('maxUses', maxUses)
          ..add('placeholderId', placeholderId))
        .toString();
  }
}

class CreateInviteRequestBuilder
    implements Builder<CreateInviteRequest, CreateInviteRequestBuilder> {
  _$CreateInviteRequest? _$v;

  int? _expiresInHours;
  int? get expiresInHours => _$this._expiresInHours;
  set expiresInHours(int? expiresInHours) =>
      _$this._expiresInHours = expiresInHours;

  int? _maxUses;
  int? get maxUses => _$this._maxUses;
  set maxUses(int? maxUses) => _$this._maxUses = maxUses;

  String? _placeholderId;
  String? get placeholderId => _$this._placeholderId;
  set placeholderId(String? placeholderId) =>
      _$this._placeholderId = placeholderId;

  CreateInviteRequestBuilder() {
    CreateInviteRequest._defaults(this);
  }

  CreateInviteRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _expiresInHours = $v.expiresInHours;
      _maxUses = $v.maxUses;
      _placeholderId = $v.placeholderId;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CreateInviteRequest other) {
    _$v = other as _$CreateInviteRequest;
  }

  @override
  void update(void Function(CreateInviteRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CreateInviteRequest build() => _build();

  _$CreateInviteRequest _build() {
    final _$result =
        _$v ??
        _$CreateInviteRequest._(
          expiresInHours: expiresInHours,
          maxUses: maxUses,
          placeholderId: placeholderId,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
