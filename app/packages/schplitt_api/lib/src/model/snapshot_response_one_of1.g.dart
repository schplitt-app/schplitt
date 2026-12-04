// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'snapshot_response_one_of1.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const SnapshotResponseOneOf1TypeEnum _$snapshotResponseOneOf1TypeEnum_member =
    const SnapshotResponseOneOf1TypeEnum._('member');

SnapshotResponseOneOf1TypeEnum _$snapshotResponseOneOf1TypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'member':
      return _$snapshotResponseOneOf1TypeEnum_member;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<SnapshotResponseOneOf1TypeEnum>
_$snapshotResponseOneOf1TypeEnumValues =
    BuiltSet<SnapshotResponseOneOf1TypeEnum>(
      const <SnapshotResponseOneOf1TypeEnum>[
        _$snapshotResponseOneOf1TypeEnum_member,
      ],
    );

Serializer<SnapshotResponseOneOf1TypeEnum>
_$snapshotResponseOneOf1TypeEnumSerializer =
    _$SnapshotResponseOneOf1TypeEnumSerializer();

class _$SnapshotResponseOneOf1TypeEnumSerializer
    implements PrimitiveSerializer<SnapshotResponseOneOf1TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'member': 'member',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'member': 'member',
  };

  @override
  final Iterable<Type> types = const <Type>[SnapshotResponseOneOf1TypeEnum];
  @override
  final String wireName = 'SnapshotResponseOneOf1TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    SnapshotResponseOneOf1TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  SnapshotResponseOneOf1TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => SnapshotResponseOneOf1TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$SnapshotResponseOneOf1 extends SnapshotResponseOneOf1 {
  @override
  final SnapshotResponseOneOf1TypeEnum type;
  @override
  final String name;
  @override
  final MemberRole role;
  @override
  final bool placeholder;

  factory _$SnapshotResponseOneOf1([
    void Function(SnapshotResponseOneOf1Builder)? updates,
  ]) => (SnapshotResponseOneOf1Builder()..update(updates))._build();

  _$SnapshotResponseOneOf1._({
    required this.type,
    required this.name,
    required this.role,
    required this.placeholder,
  }) : super._();
  @override
  SnapshotResponseOneOf1 rebuild(
    void Function(SnapshotResponseOneOf1Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  SnapshotResponseOneOf1Builder toBuilder() =>
      SnapshotResponseOneOf1Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SnapshotResponseOneOf1 &&
        type == other.type &&
        name == other.name &&
        role == other.role &&
        placeholder == other.placeholder;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, role.hashCode);
    _$hash = $jc(_$hash, placeholder.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SnapshotResponseOneOf1')
          ..add('type', type)
          ..add('name', name)
          ..add('role', role)
          ..add('placeholder', placeholder))
        .toString();
  }
}

class SnapshotResponseOneOf1Builder
    implements
        Builder<SnapshotResponseOneOf1, SnapshotResponseOneOf1Builder>,
        MemberSnapshotResponseBuilder {
  _$SnapshotResponseOneOf1? _$v;

  SnapshotResponseOneOf1TypeEnum? _type;
  SnapshotResponseOneOf1TypeEnum? get type => _$this._type;
  set type(covariant SnapshotResponseOneOf1TypeEnum? type) =>
      _$this._type = type;

  String? _name;
  String? get name => _$this._name;
  set name(covariant String? name) => _$this._name = name;

  MemberRole? _role;
  MemberRole? get role => _$this._role;
  set role(covariant MemberRole? role) => _$this._role = role;

  bool? _placeholder;
  bool? get placeholder => _$this._placeholder;
  set placeholder(covariant bool? placeholder) =>
      _$this._placeholder = placeholder;

  SnapshotResponseOneOf1Builder() {
    SnapshotResponseOneOf1._defaults(this);
  }

  SnapshotResponseOneOf1Builder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _name = $v.name;
      _role = $v.role;
      _placeholder = $v.placeholder;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant SnapshotResponseOneOf1 other) {
    _$v = other as _$SnapshotResponseOneOf1;
  }

  @override
  void update(void Function(SnapshotResponseOneOf1Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SnapshotResponseOneOf1 build() => _build();

  _$SnapshotResponseOneOf1 _build() {
    final _$result =
        _$v ??
        _$SnapshotResponseOneOf1._(
          type: BuiltValueNullFieldError.checkNotNull(
            type,
            r'SnapshotResponseOneOf1',
            'type',
          ),
          name: BuiltValueNullFieldError.checkNotNull(
            name,
            r'SnapshotResponseOneOf1',
            'name',
          ),
          role: BuiltValueNullFieldError.checkNotNull(
            role,
            r'SnapshotResponseOneOf1',
            'role',
          ),
          placeholder: BuiltValueNullFieldError.checkNotNull(
            placeholder,
            r'SnapshotResponseOneOf1',
            'placeholder',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
