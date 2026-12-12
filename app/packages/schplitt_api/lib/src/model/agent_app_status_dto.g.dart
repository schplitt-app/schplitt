// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'agent_app_status_dto.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const AgentAppStatusDto _$pending = const AgentAppStatusDto._('pending');
const AgentAppStatusDto _$approved = const AgentAppStatusDto._('approved');
const AgentAppStatusDto _$rejected = const AgentAppStatusDto._('rejected');

AgentAppStatusDto _$valueOf(String name) {
  switch (name) {
    case 'pending':
      return _$pending;
    case 'approved':
      return _$approved;
    case 'rejected':
      return _$rejected;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<AgentAppStatusDto> _$values = BuiltSet<AgentAppStatusDto>(
  const <AgentAppStatusDto>[_$pending, _$approved, _$rejected],
);

class _$AgentAppStatusDtoMeta {
  const _$AgentAppStatusDtoMeta();
  AgentAppStatusDto get pending => _$pending;
  AgentAppStatusDto get approved => _$approved;
  AgentAppStatusDto get rejected => _$rejected;
  AgentAppStatusDto valueOf(String name) => _$valueOf(name);
  BuiltSet<AgentAppStatusDto> get values => _$values;
}

mixin _$AgentAppStatusDtoMixin {
  // ignore: non_constant_identifier_names
  _$AgentAppStatusDtoMeta get AgentAppStatusDto =>
      const _$AgentAppStatusDtoMeta();
}

Serializer<AgentAppStatusDto> _$agentAppStatusDtoSerializer =
    _$AgentAppStatusDtoSerializer();

class _$AgentAppStatusDtoSerializer
    implements PrimitiveSerializer<AgentAppStatusDto> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'pending': 'pending',
    'approved': 'approved',
    'rejected': 'rejected',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'pending': 'pending',
    'approved': 'approved',
    'rejected': 'rejected',
  };

  @override
  final Iterable<Type> types = const <Type>[AgentAppStatusDto];
  @override
  final String wireName = 'AgentAppStatusDto';

  @override
  Object serialize(
    Serializers serializers,
    AgentAppStatusDto object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  AgentAppStatusDto deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => AgentAppStatusDto.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
