// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_snapshot_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class MemberSnapshotResponseBuilder {
  void replace(MemberSnapshotResponse other);
  void update(void Function(MemberSnapshotResponseBuilder) updates);
  String? get name;
  set name(String? name);

  MemberRole? get role;
  set role(MemberRole? role);

  bool? get placeholder;
  set placeholder(bool? placeholder);
}

class _$$MemberSnapshotResponse extends $MemberSnapshotResponse {
  @override
  final String name;
  @override
  final MemberRole role;
  @override
  final bool placeholder;

  factory _$$MemberSnapshotResponse([
    void Function($MemberSnapshotResponseBuilder)? updates,
  ]) => ($MemberSnapshotResponseBuilder()..update(updates))._build();

  _$$MemberSnapshotResponse._({
    required this.name,
    required this.role,
    required this.placeholder,
  }) : super._();
  @override
  $MemberSnapshotResponse rebuild(
    void Function($MemberSnapshotResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $MemberSnapshotResponseBuilder toBuilder() =>
      $MemberSnapshotResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $MemberSnapshotResponse &&
        name == other.name &&
        role == other.role &&
        placeholder == other.placeholder;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, role.hashCode);
    _$hash = $jc(_$hash, placeholder.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'$MemberSnapshotResponse')
          ..add('name', name)
          ..add('role', role)
          ..add('placeholder', placeholder))
        .toString();
  }
}

class $MemberSnapshotResponseBuilder
    implements
        Builder<$MemberSnapshotResponse, $MemberSnapshotResponseBuilder>,
        MemberSnapshotResponseBuilder {
  _$$MemberSnapshotResponse? _$v;

  String? _name;
  String? get name => _$this._name;
  set name(covariant String? name) => _$this._name = name;

  MemberRole? _role;
  MemberRole? get role => _$this._role;
  set role(covariant MemberRole? role) => _$this._role = role;

  bool? _placeholder;
  bool? get placeholder => _$this._placeholder;
  set placeholder(covariant bool? placeholder) =>
      _$this._placeholder = placeholder;

  $MemberSnapshotResponseBuilder() {
    $MemberSnapshotResponse._defaults(this);
  }

  $MemberSnapshotResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _name = $v.name;
      _role = $v.role;
      _placeholder = $v.placeholder;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant $MemberSnapshotResponse other) {
    _$v = other as _$$MemberSnapshotResponse;
  }

  @override
  void update(void Function($MemberSnapshotResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $MemberSnapshotResponse build() => _build();

  _$$MemberSnapshotResponse _build() {
    final _$result =
        _$v ??
        _$$MemberSnapshotResponse._(
          name: BuiltValueNullFieldError.checkNotNull(
            name,
            r'$MemberSnapshotResponse',
            'name',
          ),
          role: BuiltValueNullFieldError.checkNotNull(
            role,
            r'$MemberSnapshotResponse',
            'role',
          ),
          placeholder: BuiltValueNullFieldError.checkNotNull(
            placeholder,
            r'$MemberSnapshotResponse',
            'placeholder',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
