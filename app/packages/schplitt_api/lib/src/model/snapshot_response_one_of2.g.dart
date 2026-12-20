// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'snapshot_response_one_of2.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const SnapshotResponseOneOf2TypeEnum _$snapshotResponseOneOf2TypeEnum_category =
    const SnapshotResponseOneOf2TypeEnum._('category');

SnapshotResponseOneOf2TypeEnum _$snapshotResponseOneOf2TypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'category':
      return _$snapshotResponseOneOf2TypeEnum_category;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<SnapshotResponseOneOf2TypeEnum>
_$snapshotResponseOneOf2TypeEnumValues =
    BuiltSet<SnapshotResponseOneOf2TypeEnum>(
      const <SnapshotResponseOneOf2TypeEnum>[
        _$snapshotResponseOneOf2TypeEnum_category,
      ],
    );

Serializer<SnapshotResponseOneOf2TypeEnum>
_$snapshotResponseOneOf2TypeEnumSerializer =
    _$SnapshotResponseOneOf2TypeEnumSerializer();

class _$SnapshotResponseOneOf2TypeEnumSerializer
    implements PrimitiveSerializer<SnapshotResponseOneOf2TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'category': 'category',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'category': 'category',
  };

  @override
  final Iterable<Type> types = const <Type>[SnapshotResponseOneOf2TypeEnum];
  @override
  final String wireName = 'SnapshotResponseOneOf2TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    SnapshotResponseOneOf2TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  SnapshotResponseOneOf2TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => SnapshotResponseOneOf2TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$SnapshotResponseOneOf2 extends SnapshotResponseOneOf2 {
  @override
  final SnapshotResponseOneOf2TypeEnum type;
  @override
  final String name;
  @override
  final String? key;

  factory _$SnapshotResponseOneOf2([
    void Function(SnapshotResponseOneOf2Builder)? updates,
  ]) => (SnapshotResponseOneOf2Builder()..update(updates))._build();

  _$SnapshotResponseOneOf2._({required this.type, required this.name, this.key})
    : super._();
  @override
  SnapshotResponseOneOf2 rebuild(
    void Function(SnapshotResponseOneOf2Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  SnapshotResponseOneOf2Builder toBuilder() =>
      SnapshotResponseOneOf2Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SnapshotResponseOneOf2 &&
        type == other.type &&
        name == other.name &&
        key == other.key;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, key.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SnapshotResponseOneOf2')
          ..add('type', type)
          ..add('name', name)
          ..add('key', key))
        .toString();
  }
}

class SnapshotResponseOneOf2Builder
    implements
        Builder<SnapshotResponseOneOf2, SnapshotResponseOneOf2Builder>,
        CategorySnapshotResponseBuilder {
  _$SnapshotResponseOneOf2? _$v;

  SnapshotResponseOneOf2TypeEnum? _type;
  SnapshotResponseOneOf2TypeEnum? get type => _$this._type;
  set type(covariant SnapshotResponseOneOf2TypeEnum? type) =>
      _$this._type = type;

  String? _name;
  String? get name => _$this._name;
  set name(covariant String? name) => _$this._name = name;

  String? _key;
  String? get key => _$this._key;
  set key(covariant String? key) => _$this._key = key;

  SnapshotResponseOneOf2Builder() {
    SnapshotResponseOneOf2._defaults(this);
  }

  SnapshotResponseOneOf2Builder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _name = $v.name;
      _key = $v.key;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant SnapshotResponseOneOf2 other) {
    _$v = other as _$SnapshotResponseOneOf2;
  }

  @override
  void update(void Function(SnapshotResponseOneOf2Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SnapshotResponseOneOf2 build() => _build();

  _$SnapshotResponseOneOf2 _build() {
    final _$result =
        _$v ??
        _$SnapshotResponseOneOf2._(
          type: BuiltValueNullFieldError.checkNotNull(
            type,
            r'SnapshotResponseOneOf2',
            'type',
          ),
          name: BuiltValueNullFieldError.checkNotNull(
            name,
            r'SnapshotResponseOneOf2',
            'name',
          ),
          key: key,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
