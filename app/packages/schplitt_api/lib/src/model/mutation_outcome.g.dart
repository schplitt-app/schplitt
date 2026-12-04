// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mutation_outcome.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const MutationOutcome _$applied = const MutationOutcome._('applied');
const MutationOutcome _$failed = const MutationOutcome._('failed');

MutationOutcome _$valueOf(String name) {
  switch (name) {
    case 'applied':
      return _$applied;
    case 'failed':
      return _$failed;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<MutationOutcome> _$values = BuiltSet<MutationOutcome>(
  const <MutationOutcome>[_$applied, _$failed],
);

class _$MutationOutcomeMeta {
  const _$MutationOutcomeMeta();
  MutationOutcome get applied => _$applied;
  MutationOutcome get failed => _$failed;
  MutationOutcome valueOf(String name) => _$valueOf(name);
  BuiltSet<MutationOutcome> get values => _$values;
}

mixin _$MutationOutcomeMixin {
  // ignore: non_constant_identifier_names
  _$MutationOutcomeMeta get MutationOutcome => const _$MutationOutcomeMeta();
}

Serializer<MutationOutcome> _$mutationOutcomeSerializer =
    _$MutationOutcomeSerializer();

class _$MutationOutcomeSerializer
    implements PrimitiveSerializer<MutationOutcome> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'applied': 'applied',
    'failed': 'failed',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'applied': 'applied',
    'failed': 'failed',
  };

  @override
  final Iterable<Type> types = const <Type>[MutationOutcome];
  @override
  final String wireName = 'MutationOutcome';

  @override
  Object serialize(
    Serializers serializers,
    MutationOutcome object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  MutationOutcome deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => MutationOutcome.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
