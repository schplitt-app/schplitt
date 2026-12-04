// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transport_dto.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const TransportDto _$fcm = const TransportDto._('fcm');
const TransportDto _$apns = const TransportDto._('apns');
const TransportDto _$apnsSandbox = const TransportDto._('apnsSandbox');
const TransportDto _$unifiedpush = const TransportDto._('unifiedpush');

TransportDto _$valueOf(String name) {
  switch (name) {
    case 'fcm':
      return _$fcm;
    case 'apns':
      return _$apns;
    case 'apnsSandbox':
      return _$apnsSandbox;
    case 'unifiedpush':
      return _$unifiedpush;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<TransportDto> _$values = BuiltSet<TransportDto>(
  const <TransportDto>[_$fcm, _$apns, _$apnsSandbox, _$unifiedpush],
);

class _$TransportDtoMeta {
  const _$TransportDtoMeta();
  TransportDto get fcm => _$fcm;
  TransportDto get apns => _$apns;
  TransportDto get apnsSandbox => _$apnsSandbox;
  TransportDto get unifiedpush => _$unifiedpush;
  TransportDto valueOf(String name) => _$valueOf(name);
  BuiltSet<TransportDto> get values => _$values;
}

mixin _$TransportDtoMixin {
  // ignore: non_constant_identifier_names
  _$TransportDtoMeta get TransportDto => const _$TransportDtoMeta();
}

Serializer<TransportDto> _$transportDtoSerializer = _$TransportDtoSerializer();

class _$TransportDtoSerializer implements PrimitiveSerializer<TransportDto> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'fcm': 'fcm',
    'apns': 'apns',
    'apnsSandbox': 'apns_sandbox',
    'unifiedpush': 'unifiedpush',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'fcm': 'fcm',
    'apns': 'apns',
    'apns_sandbox': 'apnsSandbox',
    'unifiedpush': 'unifiedpush',
  };

  @override
  final Iterable<Type> types = const <Type>[TransportDto];
  @override
  final String wireName = 'TransportDto';

  @override
  Object serialize(
    Serializers serializers,
    TransportDto object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  TransportDto deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => TransportDto.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
