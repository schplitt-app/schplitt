// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'new_category_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$NewCategoryRequest extends NewCategoryRequest {
  @override
  final String id;
  @override
  final String name;
  @override
  final String? icon;
  @override
  final String? template;

  factory _$NewCategoryRequest([
    void Function(NewCategoryRequestBuilder)? updates,
  ]) => (NewCategoryRequestBuilder()..update(updates))._build();

  _$NewCategoryRequest._({
    required this.id,
    required this.name,
    this.icon,
    this.template,
  }) : super._();
  @override
  NewCategoryRequest rebuild(
    void Function(NewCategoryRequestBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  NewCategoryRequestBuilder toBuilder() =>
      NewCategoryRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is NewCategoryRequest &&
        id == other.id &&
        name == other.name &&
        icon == other.icon &&
        template == other.template;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, icon.hashCode);
    _$hash = $jc(_$hash, template.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'NewCategoryRequest')
          ..add('id', id)
          ..add('name', name)
          ..add('icon', icon)
          ..add('template', template))
        .toString();
  }
}

class NewCategoryRequestBuilder
    implements Builder<NewCategoryRequest, NewCategoryRequestBuilder> {
  _$NewCategoryRequest? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  String? _icon;
  String? get icon => _$this._icon;
  set icon(String? icon) => _$this._icon = icon;

  String? _template;
  String? get template => _$this._template;
  set template(String? template) => _$this._template = template;

  NewCategoryRequestBuilder() {
    NewCategoryRequest._defaults(this);
  }

  NewCategoryRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _name = $v.name;
      _icon = $v.icon;
      _template = $v.template;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(NewCategoryRequest other) {
    _$v = other as _$NewCategoryRequest;
  }

  @override
  void update(void Function(NewCategoryRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  NewCategoryRequest build() => _build();

  _$NewCategoryRequest _build() {
    final _$result =
        _$v ??
        _$NewCategoryRequest._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'NewCategoryRequest',
            'id',
          ),
          name: BuiltValueNullFieldError.checkNotNull(
            name,
            r'NewCategoryRequest',
            'name',
          ),
          icon: icon,
          template: template,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
