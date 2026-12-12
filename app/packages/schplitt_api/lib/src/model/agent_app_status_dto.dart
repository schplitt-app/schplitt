//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'agent_app_status_dto.g.dart';

/// Whether the user let an AI app in.
class AgentAppStatusDto extends EnumClass {
  @BuiltValueEnumConst(wireName: r'pending')
  static const AgentAppStatusDto pending = _$pending;
  @BuiltValueEnumConst(wireName: r'approved')
  static const AgentAppStatusDto approved = _$approved;
  @BuiltValueEnumConst(wireName: r'rejected')
  static const AgentAppStatusDto rejected = _$rejected;

  static Serializer<AgentAppStatusDto> get serializer =>
      _$agentAppStatusDtoSerializer;

  const AgentAppStatusDto._(String name) : super(name);

  static BuiltSet<AgentAppStatusDto> get values => _$values;
  static AgentAppStatusDto valueOf(String name) => _$valueOf(name);
}

/// Optionally, enum_class can generate a mixin to go with your enum for use
/// with Angular. It exposes your enum constants as getters. So, if you mix it
/// in to your Dart component class, the values become available to the
/// corresponding Angular template.
///
/// Trigger mixin generation by writing a line like this one next to your enum.
abstract class AgentAppStatusDtoMixin = Object with _$AgentAppStatusDtoMixin;
