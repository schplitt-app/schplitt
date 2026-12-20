// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'category_snapshot_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract mixin class CategorySnapshotResponseBuilder {
  void replace(CategorySnapshotResponse other);
  void update(void Function(CategorySnapshotResponseBuilder) updates);
  String? get name;
  set name(String? name);

  String? get key;
  set key(String? key);
}

class _$$CategorySnapshotResponse extends $CategorySnapshotResponse {
  @override
  final String name;
  @override
  final String? key;

  factory _$$CategorySnapshotResponse([
    void Function($CategorySnapshotResponseBuilder)? updates,
  ]) => ($CategorySnapshotResponseBuilder()..update(updates))._build();

  _$$CategorySnapshotResponse._({required this.name, this.key}) : super._();
  @override
  $CategorySnapshotResponse rebuild(
    void Function($CategorySnapshotResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  $CategorySnapshotResponseBuilder toBuilder() =>
      $CategorySnapshotResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $CategorySnapshotResponse &&
        name == other.name &&
        key == other.key;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, key.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'$CategorySnapshotResponse')
          ..add('name', name)
          ..add('key', key))
        .toString();
  }
}

class $CategorySnapshotResponseBuilder
    implements
        Builder<$CategorySnapshotResponse, $CategorySnapshotResponseBuilder>,
        CategorySnapshotResponseBuilder {
  _$$CategorySnapshotResponse? _$v;

  String? _name;
  String? get name => _$this._name;
  set name(covariant String? name) => _$this._name = name;

  String? _key;
  String? get key => _$this._key;
  set key(covariant String? key) => _$this._key = key;

  $CategorySnapshotResponseBuilder() {
    $CategorySnapshotResponse._defaults(this);
  }

  $CategorySnapshotResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _name = $v.name;
      _key = $v.key;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant $CategorySnapshotResponse other) {
    _$v = other as _$$CategorySnapshotResponse;
  }

  @override
  void update(void Function($CategorySnapshotResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $CategorySnapshotResponse build() => _build();

  _$$CategorySnapshotResponse _build() {
    final _$result =
        _$v ??
        _$$CategorySnapshotResponse._(
          name: BuiltValueNullFieldError.checkNotNull(
            name,
            r'$CategorySnapshotResponse',
            'name',
          ),
          key: key,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
