// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mutation_request_one_of8.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const MutationRequestOneOf8TypeEnum
_$mutationRequestOneOf8TypeEnum_deleteCategory =
    const MutationRequestOneOf8TypeEnum._('deleteCategory');

MutationRequestOneOf8TypeEnum _$mutationRequestOneOf8TypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'deleteCategory':
      return _$mutationRequestOneOf8TypeEnum_deleteCategory;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<MutationRequestOneOf8TypeEnum>
_$mutationRequestOneOf8TypeEnumValues = BuiltSet<MutationRequestOneOf8TypeEnum>(
  const <MutationRequestOneOf8TypeEnum>[
    _$mutationRequestOneOf8TypeEnum_deleteCategory,
  ],
);

Serializer<MutationRequestOneOf8TypeEnum>
_$mutationRequestOneOf8TypeEnumSerializer =
    _$MutationRequestOneOf8TypeEnumSerializer();

class _$MutationRequestOneOf8TypeEnumSerializer
    implements PrimitiveSerializer<MutationRequestOneOf8TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'deleteCategory': 'deleteCategory',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'deleteCategory': 'deleteCategory',
  };

  @override
  final Iterable<Type> types = const <Type>[MutationRequestOneOf8TypeEnum];
  @override
  final String wireName = 'MutationRequestOneOf8TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf8TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  MutationRequestOneOf8TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => MutationRequestOneOf8TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$MutationRequestOneOf8 extends MutationRequestOneOf8 {
  @override
  final MutationRequestOneOf8TypeEnum type;
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String categoryId;
  @override
  final int version;

  factory _$MutationRequestOneOf8([
    void Function(MutationRequestOneOf8Builder)? updates,
  ]) => (MutationRequestOneOf8Builder()..update(updates))._build();

  _$MutationRequestOneOf8._({
    required this.type,
    required this.id,
    required this.groupId,
    required this.categoryId,
    required this.version,
  }) : super._();
  @override
  MutationRequestOneOf8 rebuild(
    void Function(MutationRequestOneOf8Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  MutationRequestOneOf8Builder toBuilder() =>
      MutationRequestOneOf8Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MutationRequestOneOf8 &&
        type == other.type &&
        id == other.id &&
        groupId == other.groupId &&
        categoryId == other.categoryId &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'MutationRequestOneOf8')
          ..add('type', type)
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('categoryId', categoryId)
          ..add('version', version))
        .toString();
  }
}

class MutationRequestOneOf8Builder
    implements
        Builder<MutationRequestOneOf8, MutationRequestOneOf8Builder>,
        DeleteCategoryMutationBuilder {
  _$MutationRequestOneOf8? _$v;

  MutationRequestOneOf8TypeEnum? _type;
  MutationRequestOneOf8TypeEnum? get type => _$this._type;
  set type(covariant MutationRequestOneOf8TypeEnum? type) =>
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

  int? _version;
  int? get version => _$this._version;
  set version(covariant int? version) => _$this._version = version;

  MutationRequestOneOf8Builder() {
    MutationRequestOneOf8._defaults(this);
  }

  MutationRequestOneOf8Builder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _id = $v.id;
      _groupId = $v.groupId;
      _categoryId = $v.categoryId;
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant MutationRequestOneOf8 other) {
    _$v = other as _$MutationRequestOneOf8;
  }

  @override
  void update(void Function(MutationRequestOneOf8Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MutationRequestOneOf8 build() => _build();

  _$MutationRequestOneOf8 _build() {
    final _$result =
        _$v ??
        _$MutationRequestOneOf8._(
          type: BuiltValueNullFieldError.checkNotNull(
            type,
            r'MutationRequestOneOf8',
            'type',
          ),
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'MutationRequestOneOf8',
            'id',
          ),
          groupId: BuiltValueNullFieldError.checkNotNull(
            groupId,
            r'MutationRequestOneOf8',
            'groupId',
          ),
          categoryId: BuiltValueNullFieldError.checkNotNull(
            categoryId,
            r'MutationRequestOneOf8',
            'categoryId',
          ),
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'MutationRequestOneOf8',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
