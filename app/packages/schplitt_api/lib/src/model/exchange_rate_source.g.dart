// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'exchange_rate_source.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const ExchangeRateSource _$ecb = const ExchangeRateSource._('ecb');
const ExchangeRateSource _$manual = const ExchangeRateSource._('manual');

ExchangeRateSource _$valueOf(String name) {
  switch (name) {
    case 'ecb':
      return _$ecb;
    case 'manual':
      return _$manual;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<ExchangeRateSource> _$values = BuiltSet<ExchangeRateSource>(
  const <ExchangeRateSource>[_$ecb, _$manual],
);

class _$ExchangeRateSourceMeta {
  const _$ExchangeRateSourceMeta();
  ExchangeRateSource get ecb => _$ecb;
  ExchangeRateSource get manual => _$manual;
  ExchangeRateSource valueOf(String name) => _$valueOf(name);
  BuiltSet<ExchangeRateSource> get values => _$values;
}

mixin _$ExchangeRateSourceMixin {
  // ignore: non_constant_identifier_names
  _$ExchangeRateSourceMeta get ExchangeRateSource =>
      const _$ExchangeRateSourceMeta();
}

Serializer<ExchangeRateSource> _$exchangeRateSourceSerializer =
    _$ExchangeRateSourceSerializer();

class _$ExchangeRateSourceSerializer
    implements PrimitiveSerializer<ExchangeRateSource> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'ecb': 'ecb',
    'manual': 'manual',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'ecb': 'ecb',
    'manual': 'manual',
  };

  @override
  final Iterable<Type> types = const <Type>[ExchangeRateSource];
  @override
  final String wireName = 'ExchangeRateSource';

  @override
  Object serialize(
    Serializers serializers,
    ExchangeRateSource object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  ExchangeRateSource deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => ExchangeRateSource.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
