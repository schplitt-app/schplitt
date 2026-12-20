// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mutation_request_one_of12.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const MutationRequestOneOf12TypeEnum
_$mutationRequestOneOf12TypeEnum_restoreCategory =
    const MutationRequestOneOf12TypeEnum._('restoreCategory');

MutationRequestOneOf12TypeEnum _$mutationRequestOneOf12TypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'restoreCategory':
      return _$mutationRequestOneOf12TypeEnum_restoreCategory;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<MutationRequestOneOf12TypeEnum>
_$mutationRequestOneOf12TypeEnumValues =
    BuiltSet<MutationRequestOneOf12TypeEnum>(
      const <MutationRequestOneOf12TypeEnum>[
        _$mutationRequestOneOf12TypeEnum_restoreCategory,
      ],
    );

Serializer<MutationRequestOneOf12TypeEnum>
_$mutationRequestOneOf12TypeEnumSerializer =
    _$MutationRequestOneOf12TypeEnumSerializer();

class _$MutationRequestOneOf12TypeEnumSerializer
    implements PrimitiveSerializer<MutationRequestOneOf12TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'restoreCategory': 'restoreCategory',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'restoreCategory': 'restoreCategory',
  };

  @override
  final Iterable<Type> types = const <Type>[MutationRequestOneOf12TypeEnum];
  @override
  final String wireName = 'MutationRequestOneOf12TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf12TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  MutationRequestOneOf12TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => MutationRequestOneOf12TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$MutationRequestOneOf12 extends MutationRequestOneOf12 {
  @override
  final MutationRequestOneOf12TypeEnum type;
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String categoryId;

  factory _$MutationRequestOneOf12([
    void Function(MutationRequestOneOf12Builder)? updates,
  ]) => (MutationRequestOneOf12Builder()..update(updates))._build();

  _$MutationRequestOneOf12._({
    required this.type,
    required this.id,
    required this.groupId,
    required this.categoryId,
  }) : super._();
  @override
  MutationRequestOneOf12 rebuild(
    void Function(MutationRequestOneOf12Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  MutationRequestOneOf12Builder toBuilder() =>
      MutationRequestOneOf12Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MutationRequestOneOf12 &&
        type == other.type &&
        id == other.id &&
        groupId == other.groupId &&
        categoryId == other.categoryId;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'MutationRequestOneOf12')
          ..add('type', type)
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('categoryId', categoryId))
        .toString();
  }
}

class MutationRequestOneOf12Builder
    implements
        Builder<MutationRequestOneOf12, MutationRequestOneOf12Builder>,
        RestoreCategoryMutationBuilder {
  _$MutationRequestOneOf12? _$v;

  MutationRequestOneOf12TypeEnum? _type;
  MutationRequestOneOf12TypeEnum? get type => _$this._type;
  set type(covariant MutationRequestOneOf12TypeEnum? type) =>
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

  MutationRequestOneOf12Builder() {
    MutationRequestOneOf12._defaults(this);
  }

  MutationRequestOneOf12Builder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _id = $v.id;
      _groupId = $v.groupId;
      _categoryId = $v.categoryId;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant MutationRequestOneOf12 other) {
    _$v = other as _$MutationRequestOneOf12;
  }

  @override
  void update(void Function(MutationRequestOneOf12Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MutationRequestOneOf12 build() => _build();

  _$MutationRequestOneOf12 _build() {
    final _$result =
        _$v ??
        _$MutationRequestOneOf12._(
          type: BuiltValueNullFieldError.checkNotNull(
            type,
            r'MutationRequestOneOf12',
            'type',
          ),
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'MutationRequestOneOf12',
            'id',
          ),
          groupId: BuiltValueNullFieldError.checkNotNull(
            groupId,
            r'MutationRequestOneOf12',
            'groupId',
          ),
          categoryId: BuiltValueNullFieldError.checkNotNull(
            categoryId,
            r'MutationRequestOneOf12',
            'categoryId',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
