// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'snapshot_response_one_of.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const SnapshotResponseOneOfTypeEnum _$snapshotResponseOneOfTypeEnum_group =
    const SnapshotResponseOneOfTypeEnum._('group');

SnapshotResponseOneOfTypeEnum _$snapshotResponseOneOfTypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'group':
      return _$snapshotResponseOneOfTypeEnum_group;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<SnapshotResponseOneOfTypeEnum>
_$snapshotResponseOneOfTypeEnumValues = BuiltSet<SnapshotResponseOneOfTypeEnum>(
  const <SnapshotResponseOneOfTypeEnum>[_$snapshotResponseOneOfTypeEnum_group],
);

Serializer<SnapshotResponseOneOfTypeEnum>
_$snapshotResponseOneOfTypeEnumSerializer =
    _$SnapshotResponseOneOfTypeEnumSerializer();

class _$SnapshotResponseOneOfTypeEnumSerializer
    implements PrimitiveSerializer<SnapshotResponseOneOfTypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'group': 'group',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'group': 'group',
  };

  @override
  final Iterable<Type> types = const <Type>[SnapshotResponseOneOfTypeEnum];
  @override
  final String wireName = 'SnapshotResponseOneOfTypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    SnapshotResponseOneOfTypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  SnapshotResponseOneOfTypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => SnapshotResponseOneOfTypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$SnapshotResponseOneOf extends SnapshotResponseOneOf {
  @override
  final SnapshotResponseOneOfTypeEnum type;
  @override
  final String name;
  @override
  final String baseCurrency;
  @override
  final bool membersCanInvite;
  @override
  final bool membersCanManageMembers;
  @override
  final bool membersCanEditAllEntries;
  @override
  final bool? aiAgentsAllowed;

  factory _$SnapshotResponseOneOf([
    void Function(SnapshotResponseOneOfBuilder)? updates,
  ]) => (SnapshotResponseOneOfBuilder()..update(updates))._build();

  _$SnapshotResponseOneOf._({
    required this.type,
    required this.name,
    required this.baseCurrency,
    required this.membersCanInvite,
    required this.membersCanManageMembers,
    required this.membersCanEditAllEntries,
    this.aiAgentsAllowed,
  }) : super._();
  @override
  SnapshotResponseOneOf rebuild(
    void Function(SnapshotResponseOneOfBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  SnapshotResponseOneOfBuilder toBuilder() =>
      SnapshotResponseOneOfBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SnapshotResponseOneOf &&
        type == other.type &&
        name == other.name &&
        baseCurrency == other.baseCurrency &&
        membersCanInvite == other.membersCanInvite &&
        membersCanManageMembers == other.membersCanManageMembers &&
        membersCanEditAllEntries == other.membersCanEditAllEntries &&
        aiAgentsAllowed == other.aiAgentsAllowed;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, baseCurrency.hashCode);
    _$hash = $jc(_$hash, membersCanInvite.hashCode);
    _$hash = $jc(_$hash, membersCanManageMembers.hashCode);
    _$hash = $jc(_$hash, membersCanEditAllEntries.hashCode);
    _$hash = $jc(_$hash, aiAgentsAllowed.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SnapshotResponseOneOf')
          ..add('type', type)
          ..add('name', name)
          ..add('baseCurrency', baseCurrency)
          ..add('membersCanInvite', membersCanInvite)
          ..add('membersCanManageMembers', membersCanManageMembers)
          ..add('membersCanEditAllEntries', membersCanEditAllEntries)
          ..add('aiAgentsAllowed', aiAgentsAllowed))
        .toString();
  }
}

class SnapshotResponseOneOfBuilder
    implements
        Builder<SnapshotResponseOneOf, SnapshotResponseOneOfBuilder>,
        GroupSnapshotResponseBuilder {
  _$SnapshotResponseOneOf? _$v;

  SnapshotResponseOneOfTypeEnum? _type;
  SnapshotResponseOneOfTypeEnum? get type => _$this._type;
  set type(covariant SnapshotResponseOneOfTypeEnum? type) =>
      _$this._type = type;

  String? _name;
  String? get name => _$this._name;
  set name(covariant String? name) => _$this._name = name;

  String? _baseCurrency;
  String? get baseCurrency => _$this._baseCurrency;
  set baseCurrency(covariant String? baseCurrency) =>
      _$this._baseCurrency = baseCurrency;

  bool? _membersCanInvite;
  bool? get membersCanInvite => _$this._membersCanInvite;
  set membersCanInvite(covariant bool? membersCanInvite) =>
      _$this._membersCanInvite = membersCanInvite;

  bool? _membersCanManageMembers;
  bool? get membersCanManageMembers => _$this._membersCanManageMembers;
  set membersCanManageMembers(covariant bool? membersCanManageMembers) =>
      _$this._membersCanManageMembers = membersCanManageMembers;

  bool? _membersCanEditAllEntries;
  bool? get membersCanEditAllEntries => _$this._membersCanEditAllEntries;
  set membersCanEditAllEntries(covariant bool? membersCanEditAllEntries) =>
      _$this._membersCanEditAllEntries = membersCanEditAllEntries;

  bool? _aiAgentsAllowed;
  bool? get aiAgentsAllowed => _$this._aiAgentsAllowed;
  set aiAgentsAllowed(covariant bool? aiAgentsAllowed) =>
      _$this._aiAgentsAllowed = aiAgentsAllowed;

  SnapshotResponseOneOfBuilder() {
    SnapshotResponseOneOf._defaults(this);
  }

  SnapshotResponseOneOfBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _name = $v.name;
      _baseCurrency = $v.baseCurrency;
      _membersCanInvite = $v.membersCanInvite;
      _membersCanManageMembers = $v.membersCanManageMembers;
      _membersCanEditAllEntries = $v.membersCanEditAllEntries;
      _aiAgentsAllowed = $v.aiAgentsAllowed;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant SnapshotResponseOneOf other) {
    _$v = other as _$SnapshotResponseOneOf;
  }

  @override
  void update(void Function(SnapshotResponseOneOfBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SnapshotResponseOneOf build() => _build();

  _$SnapshotResponseOneOf _build() {
    final _$result =
        _$v ??
        _$SnapshotResponseOneOf._(
          type: BuiltValueNullFieldError.checkNotNull(
            type,
            r'SnapshotResponseOneOf',
            'type',
          ),
          name: BuiltValueNullFieldError.checkNotNull(
            name,
            r'SnapshotResponseOneOf',
            'name',
          ),
          baseCurrency: BuiltValueNullFieldError.checkNotNull(
            baseCurrency,
            r'SnapshotResponseOneOf',
            'baseCurrency',
          ),
          membersCanInvite: BuiltValueNullFieldError.checkNotNull(
            membersCanInvite,
            r'SnapshotResponseOneOf',
            'membersCanInvite',
          ),
          membersCanManageMembers: BuiltValueNullFieldError.checkNotNull(
            membersCanManageMembers,
            r'SnapshotResponseOneOf',
            'membersCanManageMembers',
          ),
          membersCanEditAllEntries: BuiltValueNullFieldError.checkNotNull(
            membersCanEditAllEntries,
            r'SnapshotResponseOneOf',
            'membersCanEditAllEntries',
          ),
          aiAgentsAllowed: aiAgentsAllowed,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
