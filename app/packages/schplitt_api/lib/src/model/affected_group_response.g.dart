// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'affected_group_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AffectedGroupResponse extends AffectedGroupResponse {
  @override
  final String id;
  @override
  final String name;

  factory _$AffectedGroupResponse([
    void Function(AffectedGroupResponseBuilder)? updates,
  ]) => (AffectedGroupResponseBuilder()..update(updates))._build();

  _$AffectedGroupResponse._({required this.id, required this.name}) : super._();
  @override
  AffectedGroupResponse rebuild(
    void Function(AffectedGroupResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  AffectedGroupResponseBuilder toBuilder() =>
      AffectedGroupResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AffectedGroupResponse &&
        id == other.id &&
        name == other.name;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AffectedGroupResponse')
          ..add('id', id)
          ..add('name', name))
        .toString();
  }
}

class AffectedGroupResponseBuilder
    implements Builder<AffectedGroupResponse, AffectedGroupResponseBuilder> {
  _$AffectedGroupResponse? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  AffectedGroupResponseBuilder() {
    AffectedGroupResponse._defaults(this);
  }

  AffectedGroupResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _name = $v.name;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AffectedGroupResponse other) {
    _$v = other as _$AffectedGroupResponse;
  }

  @override
  void update(void Function(AffectedGroupResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AffectedGroupResponse build() => _build();

  _$AffectedGroupResponse _build() {
    final _$result =
        _$v ??
        _$AffectedGroupResponse._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'AffectedGroupResponse',
            'id',
          ),
          name: BuiltValueNullFieldError.checkNotNull(
            name,
            r'AffectedGroupResponse',
            'name',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
