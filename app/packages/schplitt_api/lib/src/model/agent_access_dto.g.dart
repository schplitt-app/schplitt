// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'agent_access_dto.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const AgentAccessDto _$none = const AgentAccessDto._('none');
const AgentAccessDto _$read = const AgentAccessDto._('read');
const AgentAccessDto _$add = const AgentAccessDto._('add');
const AgentAccessDto _$editOwn = const AgentAccessDto._('editOwn');
const AgentAccessDto _$editAll = const AgentAccessDto._('editAll');

AgentAccessDto _$valueOf(String name) {
  switch (name) {
    case 'none':
      return _$none;
    case 'read':
      return _$read;
    case 'add':
      return _$add;
    case 'editOwn':
      return _$editOwn;
    case 'editAll':
      return _$editAll;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<AgentAccessDto> _$values = BuiltSet<AgentAccessDto>(
  const <AgentAccessDto>[_$none, _$read, _$add, _$editOwn, _$editAll],
);

class _$AgentAccessDtoMeta {
  const _$AgentAccessDtoMeta();
  AgentAccessDto get none => _$none;
  AgentAccessDto get read => _$read;
  AgentAccessDto get add => _$add;
  AgentAccessDto get editOwn => _$editOwn;
  AgentAccessDto get editAll => _$editAll;
  AgentAccessDto valueOf(String name) => _$valueOf(name);
  BuiltSet<AgentAccessDto> get values => _$values;
}

mixin _$AgentAccessDtoMixin {
  // ignore: non_constant_identifier_names
  _$AgentAccessDtoMeta get AgentAccessDto => const _$AgentAccessDtoMeta();
}

Serializer<AgentAccessDto> _$agentAccessDtoSerializer =
    _$AgentAccessDtoSerializer();

class _$AgentAccessDtoSerializer
    implements PrimitiveSerializer<AgentAccessDto> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'none': 'none',
    'read': 'read',
    'add': 'add',
    'editOwn': 'editOwn',
    'editAll': 'editAll',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'none': 'none',
    'read': 'read',
    'add': 'add',
    'editOwn': 'editOwn',
    'editAll': 'editAll',
  };

  @override
  final Iterable<Type> types = const <Type>[AgentAccessDto];
  @override
  final String wireName = 'AgentAccessDto';

  @override
  Object serialize(
    Serializers serializers,
    AgentAccessDto object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  AgentAccessDto deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => AgentAccessDto.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
