//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'agent_access_dto.g.dart';

/// How far AI agents may go, from nothing to changing others' entries.
class AgentAccessDto extends EnumClass {
  @BuiltValueEnumConst(wireName: r'none')
  static const AgentAccessDto none = _$none;
  @BuiltValueEnumConst(wireName: r'read')
  static const AgentAccessDto read = _$read;
  @BuiltValueEnumConst(wireName: r'add')
  static const AgentAccessDto add = _$add;
  @BuiltValueEnumConst(wireName: r'editOwn')
  static const AgentAccessDto editOwn = _$editOwn;
  @BuiltValueEnumConst(wireName: r'editAll')
  static const AgentAccessDto editAll = _$editAll;

  static Serializer<AgentAccessDto> get serializer =>
      _$agentAccessDtoSerializer;

  const AgentAccessDto._(String name) : super(name);

  static BuiltSet<AgentAccessDto> get values => _$values;
  static AgentAccessDto valueOf(String name) => _$valueOf(name);
}

/// Optionally, enum_class can generate a mixin to go with your enum for use
/// with Angular. It exposes your enum constants as getters. So, if you mix it
/// in to your Dart component class, the values become available to the
/// corresponding Angular template.
///
/// Trigger mixin generation by writing a line like this one next to your enum.
abstract class AgentAccessDtoMixin = Object with _$AgentAccessDtoMixin;
