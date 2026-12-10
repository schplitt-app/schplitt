// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mutation_request_one_of11.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const MutationRequestOneOf11TypeEnum
_$mutationRequestOneOf11TypeEnum_removeMember =
    const MutationRequestOneOf11TypeEnum._('removeMember');

MutationRequestOneOf11TypeEnum _$mutationRequestOneOf11TypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'removeMember':
      return _$mutationRequestOneOf11TypeEnum_removeMember;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<MutationRequestOneOf11TypeEnum>
_$mutationRequestOneOf11TypeEnumValues =
    BuiltSet<MutationRequestOneOf11TypeEnum>(
      const <MutationRequestOneOf11TypeEnum>[
        _$mutationRequestOneOf11TypeEnum_removeMember,
      ],
    );

Serializer<MutationRequestOneOf11TypeEnum>
_$mutationRequestOneOf11TypeEnumSerializer =
    _$MutationRequestOneOf11TypeEnumSerializer();

class _$MutationRequestOneOf11TypeEnumSerializer
    implements PrimitiveSerializer<MutationRequestOneOf11TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'removeMember': 'removeMember',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'removeMember': 'removeMember',
  };

  @override
  final Iterable<Type> types = const <Type>[MutationRequestOneOf11TypeEnum];
  @override
  final String wireName = 'MutationRequestOneOf11TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf11TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  MutationRequestOneOf11TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => MutationRequestOneOf11TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$MutationRequestOneOf11 extends MutationRequestOneOf11 {
  @override
  final MutationRequestOneOf11TypeEnum type;
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String memberId;
  @override
  final int version;

  factory _$MutationRequestOneOf11([
    void Function(MutationRequestOneOf11Builder)? updates,
  ]) => (MutationRequestOneOf11Builder()..update(updates))._build();

  _$MutationRequestOneOf11._({
    required this.type,
    required this.id,
    required this.groupId,
    required this.memberId,
    required this.version,
  }) : super._();
  @override
  MutationRequestOneOf11 rebuild(
    void Function(MutationRequestOneOf11Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  MutationRequestOneOf11Builder toBuilder() =>
      MutationRequestOneOf11Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MutationRequestOneOf11 &&
        type == other.type &&
        id == other.id &&
        groupId == other.groupId &&
        memberId == other.memberId &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, memberId.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'MutationRequestOneOf11')
          ..add('type', type)
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('memberId', memberId)
          ..add('version', version))
        .toString();
  }
}

class MutationRequestOneOf11Builder
    implements
        Builder<MutationRequestOneOf11, MutationRequestOneOf11Builder>,
        RemoveMemberMutationBuilder {
  _$MutationRequestOneOf11? _$v;

  MutationRequestOneOf11TypeEnum? _type;
  MutationRequestOneOf11TypeEnum? get type => _$this._type;
  set type(covariant MutationRequestOneOf11TypeEnum? type) =>
      _$this._type = type;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

  String? _groupId;
  String? get groupId => _$this._groupId;
  set groupId(covariant String? groupId) => _$this._groupId = groupId;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(covariant String? memberId) => _$this._memberId = memberId;

  int? _version;
  int? get version => _$this._version;
  set version(covariant int? version) => _$this._version = version;

  MutationRequestOneOf11Builder() {
    MutationRequestOneOf11._defaults(this);
  }

  MutationRequestOneOf11Builder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _id = $v.id;
      _groupId = $v.groupId;
      _memberId = $v.memberId;
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant MutationRequestOneOf11 other) {
    _$v = other as _$MutationRequestOneOf11;
  }

  @override
  void update(void Function(MutationRequestOneOf11Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MutationRequestOneOf11 build() => _build();

  _$MutationRequestOneOf11 _build() {
    final _$result =
        _$v ??
        _$MutationRequestOneOf11._(
          type: BuiltValueNullFieldError.checkNotNull(
            type,
            r'MutationRequestOneOf11',
            'type',
          ),
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'MutationRequestOneOf11',
            'id',
          ),
          groupId: BuiltValueNullFieldError.checkNotNull(
            groupId,
            r'MutationRequestOneOf11',
            'groupId',
          ),
          memberId: BuiltValueNullFieldError.checkNotNull(
            memberId,
            r'MutationRequestOneOf11',
            'memberId',
          ),
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'MutationRequestOneOf11',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
