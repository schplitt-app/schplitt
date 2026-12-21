// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'category_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CategoryResponse extends CategoryResponse {
  @override
  final String id;
  @override
  final String? key;
  @override
  final String? name;
  @override
  final String? icon;
  @override
  final String? createdBy;
  @override
  final int version;

  factory _$CategoryResponse([
    void Function(CategoryResponseBuilder)? updates,
  ]) => (CategoryResponseBuilder()..update(updates))._build();

  _$CategoryResponse._({
    required this.id,
    this.key,
    this.name,
    this.icon,
    this.createdBy,
    required this.version,
  }) : super._();
  @override
  CategoryResponse rebuild(void Function(CategoryResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  CategoryResponseBuilder toBuilder() =>
      CategoryResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CategoryResponse &&
        id == other.id &&
        key == other.key &&
        name == other.name &&
        icon == other.icon &&
        createdBy == other.createdBy &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, key.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, icon.hashCode);
    _$hash = $jc(_$hash, createdBy.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CategoryResponse')
          ..add('id', id)
          ..add('key', key)
          ..add('name', name)
          ..add('icon', icon)
          ..add('createdBy', createdBy)
          ..add('version', version))
        .toString();
  }
}

class CategoryResponseBuilder
    implements Builder<CategoryResponse, CategoryResponseBuilder> {
  _$CategoryResponse? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _key;
  String? get key => _$this._key;
  set key(String? key) => _$this._key = key;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  String? _icon;
  String? get icon => _$this._icon;
  set icon(String? icon) => _$this._icon = icon;

  String? _createdBy;
  String? get createdBy => _$this._createdBy;
  set createdBy(String? createdBy) => _$this._createdBy = createdBy;

  int? _version;
  int? get version => _$this._version;
  set version(int? version) => _$this._version = version;

  CategoryResponseBuilder() {
    CategoryResponse._defaults(this);
  }

  CategoryResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _key = $v.key;
      _name = $v.name;
      _icon = $v.icon;
      _createdBy = $v.createdBy;
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CategoryResponse other) {
    _$v = other as _$CategoryResponse;
  }

  @override
  void update(void Function(CategoryResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CategoryResponse build() => _build();

  _$CategoryResponse _build() {
    final _$result =
        _$v ??
        _$CategoryResponse._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'CategoryResponse',
            'id',
          ),
          key: key,
          name: name,
          icon: icon,
          createdBy: createdBy,
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'CategoryResponse',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
