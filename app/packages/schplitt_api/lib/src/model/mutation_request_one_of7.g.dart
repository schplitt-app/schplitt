// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mutation_request_one_of7.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const MutationRequestOneOf7TypeEnum
_$mutationRequestOneOf7TypeEnum_renameCategory =
    const MutationRequestOneOf7TypeEnum._('renameCategory');

MutationRequestOneOf7TypeEnum _$mutationRequestOneOf7TypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'renameCategory':
      return _$mutationRequestOneOf7TypeEnum_renameCategory;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<MutationRequestOneOf7TypeEnum>
_$mutationRequestOneOf7TypeEnumValues = BuiltSet<MutationRequestOneOf7TypeEnum>(
  const <MutationRequestOneOf7TypeEnum>[
    _$mutationRequestOneOf7TypeEnum_renameCategory,
  ],
);

Serializer<MutationRequestOneOf7TypeEnum>
_$mutationRequestOneOf7TypeEnumSerializer =
    _$MutationRequestOneOf7TypeEnumSerializer();

class _$MutationRequestOneOf7TypeEnumSerializer
    implements PrimitiveSerializer<MutationRequestOneOf7TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'renameCategory': 'renameCategory',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'renameCategory': 'renameCategory',
  };

  @override
  final Iterable<Type> types = const <Type>[MutationRequestOneOf7TypeEnum];
  @override
  final String wireName = 'MutationRequestOneOf7TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf7TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  MutationRequestOneOf7TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => MutationRequestOneOf7TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$MutationRequestOneOf7 extends MutationRequestOneOf7 {
  @override
  final MutationRequestOneOf7TypeEnum type;
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String categoryId;
  @override
  final RenameCategoryRequest category;

  factory _$MutationRequestOneOf7([
    void Function(MutationRequestOneOf7Builder)? updates,
  ]) => (MutationRequestOneOf7Builder()..update(updates))._build();

  _$MutationRequestOneOf7._({
    required this.type,
    required this.id,
    required this.groupId,
    required this.categoryId,
    required this.category,
  }) : super._();
  @override
  MutationRequestOneOf7 rebuild(
    void Function(MutationRequestOneOf7Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  MutationRequestOneOf7Builder toBuilder() =>
      MutationRequestOneOf7Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MutationRequestOneOf7 &&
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
    return (newBuiltValueToStringHelper(r'MutationRequestOneOf7')
          ..add('type', type)
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('categoryId', categoryId)
          ..add('category', category))
        .toString();
  }
}

class MutationRequestOneOf7Builder
    implements
        Builder<MutationRequestOneOf7, MutationRequestOneOf7Builder>,
        RenameCategoryMutationBuilder {
  _$MutationRequestOneOf7? _$v;

  MutationRequestOneOf7TypeEnum? _type;
  MutationRequestOneOf7TypeEnum? get type => _$this._type;
  set type(covariant MutationRequestOneOf7TypeEnum? type) =>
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

  RenameCategoryRequestBuilder? _category;
  RenameCategoryRequestBuilder get category =>
      _$this._category ??= RenameCategoryRequestBuilder();
  set category(covariant RenameCategoryRequestBuilder? category) =>
      _$this._category = category;

  MutationRequestOneOf7Builder() {
    MutationRequestOneOf7._defaults(this);
  }

  MutationRequestOneOf7Builder get _$this {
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
  void replace(covariant MutationRequestOneOf7 other) {
    _$v = other as _$MutationRequestOneOf7;
  }

  @override
  void update(void Function(MutationRequestOneOf7Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MutationRequestOneOf7 build() => _build();

  _$MutationRequestOneOf7 _build() {
    _$MutationRequestOneOf7 _$result;
    try {
      _$result =
          _$v ??
          _$MutationRequestOneOf7._(
            type: BuiltValueNullFieldError.checkNotNull(
              type,
              r'MutationRequestOneOf7',
              'type',
            ),
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'MutationRequestOneOf7',
              'id',
            ),
            groupId: BuiltValueNullFieldError.checkNotNull(
              groupId,
              r'MutationRequestOneOf7',
              'groupId',
            ),
            categoryId: BuiltValueNullFieldError.checkNotNull(
              categoryId,
              r'MutationRequestOneOf7',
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
          r'MutationRequestOneOf7',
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
