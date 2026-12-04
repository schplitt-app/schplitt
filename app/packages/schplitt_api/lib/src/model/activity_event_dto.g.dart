// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_event_dto.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const ActivityEventDto _$created = const ActivityEventDto._('created');
const ActivityEventDto _$changed = const ActivityEventDto._('changed');
const ActivityEventDto _$deleted = const ActivityEventDto._('deleted');
const ActivityEventDto _$added = const ActivityEventDto._('added');
const ActivityEventDto _$joined = const ActivityEventDto._('joined');
const ActivityEventDto _$left = const ActivityEventDto._('left');
const ActivityEventDto _$removed = const ActivityEventDto._('removed');
const ActivityEventDto _$accountDeleted = const ActivityEventDto._(
  'accountDeleted',
);

ActivityEventDto _$valueOf(String name) {
  switch (name) {
    case 'created':
      return _$created;
    case 'changed':
      return _$changed;
    case 'deleted':
      return _$deleted;
    case 'added':
      return _$added;
    case 'joined':
      return _$joined;
    case 'left':
      return _$left;
    case 'removed':
      return _$removed;
    case 'accountDeleted':
      return _$accountDeleted;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<ActivityEventDto> _$values = BuiltSet<ActivityEventDto>(
  const <ActivityEventDto>[
    _$created,
    _$changed,
    _$deleted,
    _$added,
    _$joined,
    _$left,
    _$removed,
    _$accountDeleted,
  ],
);

class _$ActivityEventDtoMeta {
  const _$ActivityEventDtoMeta();
  ActivityEventDto get created => _$created;
  ActivityEventDto get changed => _$changed;
  ActivityEventDto get deleted => _$deleted;
  ActivityEventDto get added => _$added;
  ActivityEventDto get joined => _$joined;
  ActivityEventDto get left => _$left;
  ActivityEventDto get removed => _$removed;
  ActivityEventDto get accountDeleted => _$accountDeleted;
  ActivityEventDto valueOf(String name) => _$valueOf(name);
  BuiltSet<ActivityEventDto> get values => _$values;
}

mixin _$ActivityEventDtoMixin {
  // ignore: non_constant_identifier_names
  _$ActivityEventDtoMeta get ActivityEventDto => const _$ActivityEventDtoMeta();
}

Serializer<ActivityEventDto> _$activityEventDtoSerializer =
    _$ActivityEventDtoSerializer();

class _$ActivityEventDtoSerializer
    implements PrimitiveSerializer<ActivityEventDto> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'created': 'created',
    'changed': 'changed',
    'deleted': 'deleted',
    'added': 'added',
    'joined': 'joined',
    'left': 'left',
    'removed': 'removed',
    'accountDeleted': 'account_deleted',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'created': 'created',
    'changed': 'changed',
    'deleted': 'deleted',
    'added': 'added',
    'joined': 'joined',
    'left': 'left',
    'removed': 'removed',
    'account_deleted': 'accountDeleted',
  };

  @override
  final Iterable<Type> types = const <Type>[ActivityEventDto];
  @override
  final String wireName = 'ActivityEventDto';

  @override
  Object serialize(
    Serializers serializers,
    ActivityEventDto object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  ActivityEventDto deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => ActivityEventDto.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
