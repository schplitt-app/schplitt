// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mutation_request_one_of6.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const MutationRequestOneOf6TypeEnum
_$mutationRequestOneOf6TypeEnum_addCategory =
    const MutationRequestOneOf6TypeEnum._('addCategory');

MutationRequestOneOf6TypeEnum _$mutationRequestOneOf6TypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'addCategory':
      return _$mutationRequestOneOf6TypeEnum_addCategory;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<MutationRequestOneOf6TypeEnum>
_$mutationRequestOneOf6TypeEnumValues = BuiltSet<MutationRequestOneOf6TypeEnum>(
  const <MutationRequestOneOf6TypeEnum>[
    _$mutationRequestOneOf6TypeEnum_addCategory,
  ],
);

Serializer<MutationRequestOneOf6TypeEnum>
_$mutationRequestOneOf6TypeEnumSerializer =
    _$MutationRequestOneOf6TypeEnumSerializer();

class _$MutationRequestOneOf6TypeEnumSerializer
    implements PrimitiveSerializer<MutationRequestOneOf6TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'addCategory': 'addCategory',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'addCategory': 'addCategory',
  };

  @override
  final Iterable<Type> types = const <Type>[MutationRequestOneOf6TypeEnum];
  @override
  final String wireName = 'MutationRequestOneOf6TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf6TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  MutationRequestOneOf6TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => MutationRequestOneOf6TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$MutationRequestOneOf6 extends MutationRequestOneOf6 {
  @override
  final MutationRequestOneOf6TypeEnum type;
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String categoryId;
  @override
  final AddCategoryRequest category;

  factory _$MutationRequestOneOf6([
    void Function(MutationRequestOneOf6Builder)? updates,
  ]) => (MutationRequestOneOf6Builder()..update(updates))._build();

  _$MutationRequestOneOf6._({
    required this.type,
    required this.id,
    required this.groupId,
    required this.categoryId,
    required this.category,
  }) : super._();
  @override
  MutationRequestOneOf6 rebuild(
    void Function(MutationRequestOneOf6Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  MutationRequestOneOf6Builder toBuilder() =>
      MutationRequestOneOf6Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MutationRequestOneOf6 &&
        type == other.type &&
        id == other.id &&
        groupId == other.groupId &&
        categoryId == other.categoryId &&
        category == other.category;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jc(_$hash, category.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'MutationRequestOneOf6')
          ..add('type', type)
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('categoryId', categoryId)
          ..add('category', category))
        .toString();
  }
}

class MutationRequestOneOf6Builder
    implements
        Builder<MutationRequestOneOf6, MutationRequestOneOf6Builder>,
        AddCategoryMutationBuilder {
  _$MutationRequestOneOf6? _$v;

  MutationRequestOneOf6TypeEnum? _type;
  MutationRequestOneOf6TypeEnum? get type => _$this._type;
  set type(covariant MutationRequestOneOf6TypeEnum? type) =>
      _$this._type = type;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

  String? _groupId;
  String? get groupId => _$this._groupId;
  set groupId(covariant String? groupId) => _$this._groupId = groupId;

  String? _categoryId;
  String? get categoryId => _$this._categoryId;
  set categoryId(covariant String? categoryId) =>
      _$this._categoryId = categoryId;

  AddCategoryRequestBuilder? _category;
  AddCategoryRequestBuilder get category =>
      _$this._category ??= AddCategoryRequestBuilder();
  set category(covariant AddCategoryRequestBuilder? category) =>
      _$this._category = category;

  MutationRequestOneOf6Builder() {
    MutationRequestOneOf6._defaults(this);
  }

  MutationRequestOneOf6Builder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _id = $v.id;
      _groupId = $v.groupId;
      _categoryId = $v.categoryId;
      _category = $v.category.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant MutationRequestOneOf6 other) {
    _$v = other as _$MutationRequestOneOf6;
  }

  @override
  void update(void Function(MutationRequestOneOf6Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MutationRequestOneOf6 build() => _build();

  _$MutationRequestOneOf6 _build() {
    _$MutationRequestOneOf6 _$result;
    try {
      _$result =
          _$v ??
          _$MutationRequestOneOf6._(
            type: BuiltValueNullFieldError.checkNotNull(
              type,
              r'MutationRequestOneOf6',
              'type',
            ),
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'MutationRequestOneOf6',
              'id',
            ),
            groupId: BuiltValueNullFieldError.checkNotNull(
              groupId,
              r'MutationRequestOneOf6',
              'groupId',
            ),
            categoryId: BuiltValueNullFieldError.checkNotNull(
              categoryId,
              r'MutationRequestOneOf6',
              'categoryId',
            ),
            category: category.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'category';
        category.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'MutationRequestOneOf6',
          _$failedField,
          e.toString(),
        );
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
