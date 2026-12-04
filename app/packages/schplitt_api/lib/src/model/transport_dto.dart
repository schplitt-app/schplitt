//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'transport_dto.g.dart';

/// How notifications reach the device.
class TransportDto extends EnumClass {
  @BuiltValueEnumConst(wireName: r'fcm')
  static const TransportDto fcm = _$fcm;
  @BuiltValueEnumConst(wireName: r'apns')
  static const TransportDto apns = _$apns;
  @BuiltValueEnumConst(wireName: r'apns_sandbox')
  static const TransportDto apnsSandbox = _$apnsSandbox;
  @BuiltValueEnumConst(wireName: r'unifiedpush')
  static const TransportDto unifiedpush = _$unifiedpush;

  static Serializer<TransportDto> get serializer => _$transportDtoSerializer;

  const TransportDto._(String name) : super(name);

  static BuiltSet<TransportDto> get values => _$values;
  static TransportDto valueOf(String name) => _$valueOf(name);
}

/// Optionally, enum_class can generate a mixin to go with your enum for use
/// with Angular. It exposes your enum constants as getters. So, if you mix it
/// in to your Dart component class, the values become available to the
/// corresponding Angular template.
///
/// Trigger mixin generation by writing a line like this one next to your enum.
abstract class TransportDtoMixin = Object with _$TransportDtoMixin;
