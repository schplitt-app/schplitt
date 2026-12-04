//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'activity_event_dto.g.dart';

/// What happened to the object.
class ActivityEventDto extends EnumClass {
  @BuiltValueEnumConst(wireName: r'created')
  static const ActivityEventDto created = _$created;
  @BuiltValueEnumConst(wireName: r'changed')
  static const ActivityEventDto changed = _$changed;
  @BuiltValueEnumConst(wireName: r'deleted')
  static const ActivityEventDto deleted = _$deleted;
  @BuiltValueEnumConst(wireName: r'added')
  static const ActivityEventDto added = _$added;
  @BuiltValueEnumConst(wireName: r'joined')
  static const ActivityEventDto joined = _$joined;
  @BuiltValueEnumConst(wireName: r'left')
  static const ActivityEventDto left = _$left;
  @BuiltValueEnumConst(wireName: r'removed')
  static const ActivityEventDto removed = _$removed;
  @BuiltValueEnumConst(wireName: r'account_deleted')
  static const ActivityEventDto accountDeleted = _$accountDeleted;

  static Serializer<ActivityEventDto> get serializer =>
      _$activityEventDtoSerializer;

  const ActivityEventDto._(String name) : super(name);

  static BuiltSet<ActivityEventDto> get values => _$values;
  static ActivityEventDto valueOf(String name) => _$valueOf(name);
}

/// Optionally, enum_class can generate a mixin to go with your enum for use
/// with Angular. It exposes your enum constants as getters. So, if you mix it
/// in to your Dart component class, the values become available to the
/// corresponding Angular template.
///
/// Trigger mixin generation by writing a line like this one next to your enum.
abstract class ActivityEventDtoMixin = Object with _$ActivityEventDtoMixin;
