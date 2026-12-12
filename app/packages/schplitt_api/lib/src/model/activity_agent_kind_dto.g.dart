// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_agent_kind_dto.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const ActivityAgentKindDto _$app = const ActivityAgentKindDto._('app');
const ActivityAgentKindDto _$key = const ActivityAgentKindDto._('key');

ActivityAgentKindDto _$valueOf(String name) {
  switch (name) {
    case 'app':
      return _$app;
    case 'key':
      return _$key;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<ActivityAgentKindDto> _$values = BuiltSet<ActivityAgentKindDto>(
  const <ActivityAgentKindDto>[_$app, _$key],
);

class _$ActivityAgentKindDtoMeta {
  const _$ActivityAgentKindDtoMeta();
  ActivityAgentKindDto get app => _$app;
  ActivityAgentKindDto get key => _$key;
  ActivityAgentKindDto valueOf(String name) => _$valueOf(name);
  BuiltSet<ActivityAgentKindDto> get values => _$values;
}

mixin _$ActivityAgentKindDtoMixin {
  // ignore: non_constant_identifier_names
  _$ActivityAgentKindDtoMeta get ActivityAgentKindDto =>
      const _$ActivityAgentKindDtoMeta();
}

Serializer<ActivityAgentKindDto> _$activityAgentKindDtoSerializer =
    _$ActivityAgentKindDtoSerializer();

class _$ActivityAgentKindDtoSerializer
    implements PrimitiveSerializer<ActivityAgentKindDto> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'app': 'app',
    'key': 'key',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'app': 'app',
    'key': 'key',
  };

  @override
  final Iterable<Type> types = const <Type>[ActivityAgentKindDto];
  @override
  final String wireName = 'ActivityAgentKindDto';

  @override
  Object serialize(
    Serializers serializers,
    ActivityAgentKindDto object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  ActivityAgentKindDto deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => ActivityAgentKindDto.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
