//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'exchange_rate_source.g.dart';

/// Where the exchange rate came from.
class ExchangeRateSource extends EnumClass {
  @BuiltValueEnumConst(wireName: r'ecb')
  static const ExchangeRateSource ecb = _$ecb;
  @BuiltValueEnumConst(wireName: r'manual')
  static const ExchangeRateSource manual = _$manual;

  static Serializer<ExchangeRateSource> get serializer =>
      _$exchangeRateSourceSerializer;

  const ExchangeRateSource._(String name) : super(name);

  static BuiltSet<ExchangeRateSource> get values => _$values;
  static ExchangeRateSource valueOf(String name) => _$valueOf(name);
}

/// Optionally, enum_class can generate a mixin to go with your enum for use
/// with Angular. It exposes your enum constants as getters. So, if you mix it
/// in to your Dart component class, the values become available to the
/// corresponding Angular template.
///
/// Trigger mixin generation by writing a line like this one next to your enum.
abstract class ExchangeRateSourceMixin = Object with _$ExchangeRateSourceMixin;
