// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'split_method.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const SplitMethod _$equal = const SplitMethod._('equal');
const SplitMethod _$shares = const SplitMethod._('shares');
const SplitMethod _$percent = const SplitMethod._('percent');
const SplitMethod _$exact = const SplitMethod._('exact');

SplitMethod _$valueOf(String name) {
  switch (name) {
    case 'equal':
      return _$equal;
    case 'shares':
      return _$shares;
    case 'percent':
      return _$percent;
    case 'exact':
      return _$exact;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<SplitMethod> _$values = BuiltSet<SplitMethod>(
  const <SplitMethod>[_$equal, _$shares, _$percent, _$exact],
);

class _$SplitMethodMeta {
  const _$SplitMethodMeta();
  SplitMethod get equal => _$equal;
  SplitMethod get shares => _$shares;
  SplitMethod get percent => _$percent;
  SplitMethod get exact => _$exact;
  SplitMethod valueOf(String name) => _$valueOf(name);
  BuiltSet<SplitMethod> get values => _$values;
}

mixin _$SplitMethodMixin {
  // ignore: non_constant_identifier_names
  _$SplitMethodMeta get SplitMethod => const _$SplitMethodMeta();
}

Serializer<SplitMethod> _$splitMethodSerializer = _$SplitMethodSerializer();

class _$SplitMethodSerializer implements PrimitiveSerializer<SplitMethod> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'equal': 'equal',
    'shares': 'shares',
    'percent': 'percent',
    'exact': 'exact',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'equal': 'equal',
    'shares': 'shares',
    'percent': 'percent',
    'exact': 'exact',
  };

  @override
  final Iterable<Type> types = const <Type>[SplitMethod];
  @override
  final String wireName = 'SplitMethod';

  @override
  Object serialize(
    Serializers serializers,
    SplitMethod object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  SplitMethod deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => SplitMethod.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
