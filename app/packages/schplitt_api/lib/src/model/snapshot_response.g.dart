// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'snapshot_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const SnapshotResponseTypeEnum _$snapshotResponseTypeEnum_group =
    const SnapshotResponseTypeEnum._('group');
const SnapshotResponseTypeEnum _$snapshotResponseTypeEnum_member =
    const SnapshotResponseTypeEnum._('member');
const SnapshotResponseTypeEnum _$snapshotResponseTypeEnum_category =
    const SnapshotResponseTypeEnum._('category');
const SnapshotResponseTypeEnum _$snapshotResponseTypeEnum_expense =
    const SnapshotResponseTypeEnum._('expense');
const SnapshotResponseTypeEnum _$snapshotResponseTypeEnum_payment =
    const SnapshotResponseTypeEnum._('payment');

SnapshotResponseTypeEnum _$snapshotResponseTypeEnumValueOf(String name) {
  switch (name) {
    case 'group':
      return _$snapshotResponseTypeEnum_group;
    case 'member':
      return _$snapshotResponseTypeEnum_member;
    case 'category':
      return _$snapshotResponseTypeEnum_category;
    case 'expense':
      return _$snapshotResponseTypeEnum_expense;
    case 'payment':
      return _$snapshotResponseTypeEnum_payment;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<SnapshotResponseTypeEnum> _$snapshotResponseTypeEnumValues =
    BuiltSet<SnapshotResponseTypeEnum>(const <SnapshotResponseTypeEnum>[
      _$snapshotResponseTypeEnum_group,
      _$snapshotResponseTypeEnum_member,
      _$snapshotResponseTypeEnum_category,
      _$snapshotResponseTypeEnum_expense,
      _$snapshotResponseTypeEnum_payment,
    ]);

Serializer<SnapshotResponseTypeEnum> _$snapshotResponseTypeEnumSerializer =
    _$SnapshotResponseTypeEnumSerializer();

class _$SnapshotResponseTypeEnumSerializer
    implements PrimitiveSerializer<SnapshotResponseTypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'group': 'group',
    'member': 'member',
    'category': 'category',
    'expense': 'expense',
    'payment': 'payment',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'group': 'group',
    'member': 'member',
    'category': 'category',
    'expense': 'expense',
    'payment': 'payment',
  };

  @override
  final Iterable<Type> types = const <Type>[SnapshotResponseTypeEnum];
  @override
  final String wireName = 'SnapshotResponseTypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    SnapshotResponseTypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  SnapshotResponseTypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => SnapshotResponseTypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$SnapshotResponse extends SnapshotResponse {
  @override
  final OneOf oneOf;

  factory _$SnapshotResponse([
    void Function(SnapshotResponseBuilder)? updates,
  ]) => (SnapshotResponseBuilder()..update(updates))._build();

  _$SnapshotResponse._({required this.oneOf}) : super._();
  @override
  SnapshotResponse rebuild(void Function(SnapshotResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SnapshotResponseBuilder toBuilder() =>
      SnapshotResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SnapshotResponse && oneOf == other.oneOf;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, oneOf.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(
      r'SnapshotResponse',
    )..add('oneOf', oneOf)).toString();
  }
}

class SnapshotResponseBuilder
    implements Builder<SnapshotResponse, SnapshotResponseBuilder> {
  _$SnapshotResponse? _$v;

  OneOf? _oneOf;
  OneOf? get oneOf => _$this._oneOf;
  set oneOf(OneOf? oneOf) => _$this._oneOf = oneOf;

  SnapshotResponseBuilder() {
    SnapshotResponse._defaults(this);
  }

  SnapshotResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _oneOf = $v.oneOf;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SnapshotResponse other) {
    _$v = other as _$SnapshotResponse;
  }

  @override
  void update(void Function(SnapshotResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SnapshotResponse build() => _build();

  _$SnapshotResponse _build() {
    final _$result =
        _$v ??
        _$SnapshotResponse._(
          oneOf: BuiltValueNullFieldError.checkNotNull(
            oneOf,
            r'SnapshotResponse',
            'oneOf',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
