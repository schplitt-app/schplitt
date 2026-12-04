// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'entry_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const EntryResponseTypeEnum _$entryResponseTypeEnum_expense =
    const EntryResponseTypeEnum._('expense');
const EntryResponseTypeEnum _$entryResponseTypeEnum_payment =
    const EntryResponseTypeEnum._('payment');

EntryResponseTypeEnum _$entryResponseTypeEnumValueOf(String name) {
  switch (name) {
    case 'expense':
      return _$entryResponseTypeEnum_expense;
    case 'payment':
      return _$entryResponseTypeEnum_payment;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<EntryResponseTypeEnum> _$entryResponseTypeEnumValues =
    BuiltSet<EntryResponseTypeEnum>(const <EntryResponseTypeEnum>[
      _$entryResponseTypeEnum_expense,
      _$entryResponseTypeEnum_payment,
    ]);

Serializer<EntryResponseTypeEnum> _$entryResponseTypeEnumSerializer =
    _$EntryResponseTypeEnumSerializer();

class _$EntryResponseTypeEnumSerializer
    implements PrimitiveSerializer<EntryResponseTypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'expense': 'expense',
    'payment': 'payment',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'expense': 'expense',
    'payment': 'payment',
  };

  @override
  final Iterable<Type> types = const <Type>[EntryResponseTypeEnum];
  @override
  final String wireName = 'EntryResponseTypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    EntryResponseTypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  EntryResponseTypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => EntryResponseTypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$EntryResponse extends EntryResponse {
  @override
  final OneOf oneOf;

  factory _$EntryResponse([void Function(EntryResponseBuilder)? updates]) =>
      (EntryResponseBuilder()..update(updates))._build();

  _$EntryResponse._({required this.oneOf}) : super._();
  @override
  EntryResponse rebuild(void Function(EntryResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  EntryResponseBuilder toBuilder() => EntryResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is EntryResponse && oneOf == other.oneOf;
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
      r'EntryResponse',
    )..add('oneOf', oneOf)).toString();
  }
}

class EntryResponseBuilder
    implements Builder<EntryResponse, EntryResponseBuilder> {
  _$EntryResponse? _$v;

  OneOf? _oneOf;
  OneOf? get oneOf => _$this._oneOf;
  set oneOf(OneOf? oneOf) => _$this._oneOf = oneOf;

  EntryResponseBuilder() {
    EntryResponse._defaults(this);
  }

  EntryResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _oneOf = $v.oneOf;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(EntryResponse other) {
    _$v = other as _$EntryResponse;
  }

  @override
  void update(void Function(EntryResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  EntryResponse build() => _build();

  _$EntryResponse _build() {
    final _$result =
        _$v ??
        _$EntryResponse._(
          oneOf: BuiltValueNullFieldError.checkNotNull(
            oneOf,
            r'EntryResponse',
            'oneOf',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
