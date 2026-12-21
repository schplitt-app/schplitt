// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'add_category_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AddCategoryRequest extends AddCategoryRequest {
  @override
  final String name;
  @override
  final String? icon;

  factory _$AddCategoryRequest([
    void Function(AddCategoryRequestBuilder)? updates,
  ]) => (AddCategoryRequestBuilder()..update(updates))._build();

  _$AddCategoryRequest._({required this.name, this.icon}) : super._();
  @override
  AddCategoryRequest rebuild(
    void Function(AddCategoryRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  AddCategoryRequestBuilder toBuilder() =>
      AddCategoryRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AddCategoryRequest &&
        name == other.name &&
        icon == other.icon;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, icon.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AddCategoryRequest')
          ..add('name', name)
          ..add('icon', icon))
        .toString();
  }
}

class AddCategoryRequestBuilder
    implements Builder<AddCategoryRequest, AddCategoryRequestBuilder> {
  _$AddCategoryRequest? _$v;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  String? _icon;
  String? get icon => _$this._icon;
  set icon(String? icon) => _$this._icon = icon;

  AddCategoryRequestBuilder() {
    AddCategoryRequest._defaults(this);
  }

  AddCategoryRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _name = $v.name;
      _icon = $v.icon;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AddCategoryRequest other) {
    _$v = other as _$AddCategoryRequest;
  }

  @override
  void update(void Function(AddCategoryRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AddCategoryRequest build() => _build();

  _$AddCategoryRequest _build() {
    final _$result =
        _$v ??
        _$AddCategoryRequest._(
          name: BuiltValueNullFieldError.checkNotNull(
            name,
            r'AddCategoryRequest',
            'name',
          ),
          icon: icon,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
