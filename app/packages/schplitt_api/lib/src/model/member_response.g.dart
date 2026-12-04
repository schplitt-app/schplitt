// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$MemberResponse extends MemberResponse {
  @override
  final String id;
  @override
  final String displayName;
  @override
  final MemberRole role;
  @override
  final bool placeholder;
  @override
  final bool removed;
  @override
  final int version;

  factory _$MemberResponse([void Function(MemberResponseBuilder)? updates]) =>
      (MemberResponseBuilder()..update(updates))._build();

  _$MemberResponse._({
    required this.id,
    required this.displayName,
    required this.role,
    required this.placeholder,
    required this.removed,
    required this.version,
  }) : super._();
  @override
  MemberResponse rebuild(void Function(MemberResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  MemberResponseBuilder toBuilder() => MemberResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MemberResponse &&
        id == other.id &&
        displayName == other.displayName &&
        role == other.role &&
        placeholder == other.placeholder &&
        removed == other.removed &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, displayName.hashCode);
    _$hash = $jc(_$hash, role.hashCode);
    _$hash = $jc(_$hash, placeholder.hashCode);
    _$hash = $jc(_$hash, removed.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'MemberResponse')
          ..add('id', id)
          ..add('displayName', displayName)
          ..add('role', role)
          ..add('placeholder', placeholder)
          ..add('removed', removed)
          ..add('version', version))
        .toString();
  }
}

class MemberResponseBuilder
    implements Builder<MemberResponse, MemberResponseBuilder> {
  _$MemberResponse? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _displayName;
  String? get displayName => _$this._displayName;
  set displayName(String? displayName) => _$this._displayName = displayName;

  MemberRole? _role;
  MemberRole? get role => _$this._role;
  set role(MemberRole? role) => _$this._role = role;

  bool? _placeholder;
  bool? get placeholder => _$this._placeholder;
  set placeholder(bool? placeholder) => _$this._placeholder = placeholder;

  bool? _removed;
  bool? get removed => _$this._removed;
  set removed(bool? removed) => _$this._removed = removed;

  int? _version;
  int? get version => _$this._version;
  set version(int? version) => _$this._version = version;

  MemberResponseBuilder() {
    MemberResponse._defaults(this);
  }

  MemberResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _displayName = $v.displayName;
      _role = $v.role;
      _placeholder = $v.placeholder;
      _removed = $v.removed;
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(MemberResponse other) {
    _$v = other as _$MemberResponse;
  }

  @override
  void update(void Function(MemberResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MemberResponse build() => _build();

  _$MemberResponse _build() {
    final _$result =
        _$v ??
        _$MemberResponse._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'MemberResponse',
            'id',
          ),
          displayName: BuiltValueNullFieldError.checkNotNull(
            displayName,
            r'MemberResponse',
            'displayName',
          ),
          role: BuiltValueNullFieldError.checkNotNull(
            role,
            r'MemberResponse',
            'role',
          ),
          placeholder: BuiltValueNullFieldError.checkNotNull(
            placeholder,
            r'MemberResponse',
            'placeholder',
          ),
          removed: BuiltValueNullFieldError.checkNotNull(
            removed,
            r'MemberResponse',
            'removed',
          ),
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'MemberResponse',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
