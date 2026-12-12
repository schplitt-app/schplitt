// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_field_dto.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const ActivityFieldDto _$name_ = const ActivityFieldDto._('name_');
const ActivityFieldDto _$baseCurrency = const ActivityFieldDto._(
  'baseCurrency',
);
const ActivityFieldDto _$membersCanInvite = const ActivityFieldDto._(
  'membersCanInvite',
);
const ActivityFieldDto _$membersCanManageMembers = const ActivityFieldDto._(
  'membersCanManageMembers',
);
const ActivityFieldDto _$membersCanEditAllEntries = const ActivityFieldDto._(
  'membersCanEditAllEntries',
);
const ActivityFieldDto _$aiAgentsAllowed = const ActivityFieldDto._(
  'aiAgentsAllowed',
);
const ActivityFieldDto _$role = const ActivityFieldDto._('role');
const ActivityFieldDto _$title = const ActivityFieldDto._('title');
const ActivityFieldDto _$category = const ActivityFieldDto._('category');
const ActivityFieldDto _$date = const ActivityFieldDto._('date');
const ActivityFieldDto _$amount = const ActivityFieldDto._('amount');
const ActivityFieldDto _$payers = const ActivityFieldDto._('payers');
const ActivityFieldDto _$shares = const ActivityFieldDto._('shares');
const ActivityFieldDto _$note = const ActivityFieldDto._('note');
const ActivityFieldDto _$from = const ActivityFieldDto._('from');
const ActivityFieldDto _$to = const ActivityFieldDto._('to');

ActivityFieldDto _$valueOf(String name) {
  switch (name) {
    case 'name_':
      return _$name_;
    case 'baseCurrency':
      return _$baseCurrency;
    case 'membersCanInvite':
      return _$membersCanInvite;
    case 'membersCanManageMembers':
      return _$membersCanManageMembers;
    case 'membersCanEditAllEntries':
      return _$membersCanEditAllEntries;
    case 'aiAgentsAllowed':
      return _$aiAgentsAllowed;
    case 'role':
      return _$role;
    case 'title':
      return _$title;
    case 'category':
      return _$category;
    case 'date':
      return _$date;
    case 'amount':
      return _$amount;
    case 'payers':
      return _$payers;
    case 'shares':
      return _$shares;
    case 'note':
      return _$note;
    case 'from':
      return _$from;
    case 'to':
      return _$to;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<ActivityFieldDto> _$values = BuiltSet<ActivityFieldDto>(
  const <ActivityFieldDto>[
    _$name_,
    _$baseCurrency,
    _$membersCanInvite,
    _$membersCanManageMembers,
    _$membersCanEditAllEntries,
    _$aiAgentsAllowed,
    _$role,
    _$title,
    _$category,
    _$date,
    _$amount,
    _$payers,
    _$shares,
    _$note,
    _$from,
    _$to,
  ],
);

class _$ActivityFieldDtoMeta {
  const _$ActivityFieldDtoMeta();
  ActivityFieldDto get name_ => _$name_;
  ActivityFieldDto get baseCurrency => _$baseCurrency;
  ActivityFieldDto get membersCanInvite => _$membersCanInvite;
  ActivityFieldDto get membersCanManageMembers => _$membersCanManageMembers;
  ActivityFieldDto get membersCanEditAllEntries => _$membersCanEditAllEntries;
  ActivityFieldDto get aiAgentsAllowed => _$aiAgentsAllowed;
  ActivityFieldDto get role => _$role;
  ActivityFieldDto get title => _$title;
  ActivityFieldDto get category => _$category;
  ActivityFieldDto get date => _$date;
  ActivityFieldDto get amount => _$amount;
  ActivityFieldDto get payers => _$payers;
  ActivityFieldDto get shares => _$shares;
  ActivityFieldDto get note => _$note;
  ActivityFieldDto get from => _$from;
  ActivityFieldDto get to => _$to;
  ActivityFieldDto valueOf(String name) => _$valueOf(name);
  BuiltSet<ActivityFieldDto> get values => _$values;
}

mixin _$ActivityFieldDtoMixin {
  // ignore: non_constant_identifier_names
  _$ActivityFieldDtoMeta get ActivityFieldDto => const _$ActivityFieldDtoMeta();
}

Serializer<ActivityFieldDto> _$activityFieldDtoSerializer =
    _$ActivityFieldDtoSerializer();

class _$ActivityFieldDtoSerializer
    implements PrimitiveSerializer<ActivityFieldDto> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'name_': 'name',
    'baseCurrency': 'baseCurrency',
    'membersCanInvite': 'membersCanInvite',
    'membersCanManageMembers': 'membersCanManageMembers',
    'membersCanEditAllEntries': 'membersCanEditAllEntries',
    'aiAgentsAllowed': 'aiAgentsAllowed',
    'role': 'role',
    'title': 'title',
    'category': 'category',
    'date': 'date',
    'amount': 'amount',
    'payers': 'payers',
    'shares': 'shares',
    'note': 'note',
    'from': 'from',
    'to': 'to',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'name': 'name_',
    'baseCurrency': 'baseCurrency',
    'membersCanInvite': 'membersCanInvite',
    'membersCanManageMembers': 'membersCanManageMembers',
    'membersCanEditAllEntries': 'membersCanEditAllEntries',
    'aiAgentsAllowed': 'aiAgentsAllowed',
    'role': 'role',
    'title': 'title',
    'category': 'category',
    'date': 'date',
    'amount': 'amount',
    'payers': 'payers',
    'shares': 'shares',
    'note': 'note',
    'from': 'from',
    'to': 'to',
  };

  @override
  final Iterable<Type> types = const <Type>[ActivityFieldDto];
  @override
  final String wireName = 'ActivityFieldDto';

  @override
  Object serialize(
    Serializers serializers,
    ActivityFieldDto object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  ActivityFieldDto deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => ActivityFieldDto.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
