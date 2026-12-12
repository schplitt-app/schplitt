//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'activity_field_dto.g.dart';

/// A field the change touched.
class ActivityFieldDto extends EnumClass {
  @BuiltValueEnumConst(wireName: r'name')
  static const ActivityFieldDto name_ = _$name_;
  @BuiltValueEnumConst(wireName: r'baseCurrency')
  static const ActivityFieldDto baseCurrency = _$baseCurrency;
  @BuiltValueEnumConst(wireName: r'membersCanInvite')
  static const ActivityFieldDto membersCanInvite = _$membersCanInvite;
  @BuiltValueEnumConst(wireName: r'membersCanManageMembers')
  static const ActivityFieldDto membersCanManageMembers =
      _$membersCanManageMembers;
  @BuiltValueEnumConst(wireName: r'membersCanEditAllEntries')
  static const ActivityFieldDto membersCanEditAllEntries =
      _$membersCanEditAllEntries;
  @BuiltValueEnumConst(wireName: r'aiAgentsAllowed')
  static const ActivityFieldDto aiAgentsAllowed = _$aiAgentsAllowed;
  @BuiltValueEnumConst(wireName: r'role')
  static const ActivityFieldDto role = _$role;
  @BuiltValueEnumConst(wireName: r'title')
  static const ActivityFieldDto title = _$title;
  @BuiltValueEnumConst(wireName: r'category')
  static const ActivityFieldDto category = _$category;
  @BuiltValueEnumConst(wireName: r'date')
  static const ActivityFieldDto date = _$date;
  @BuiltValueEnumConst(wireName: r'amount')
  static const ActivityFieldDto amount = _$amount;
  @BuiltValueEnumConst(wireName: r'payers')
  static const ActivityFieldDto payers = _$payers;
  @BuiltValueEnumConst(wireName: r'shares')
  static const ActivityFieldDto shares = _$shares;
  @BuiltValueEnumConst(wireName: r'note')
  static const ActivityFieldDto note = _$note;
  @BuiltValueEnumConst(wireName: r'from')
  static const ActivityFieldDto from = _$from;
  @BuiltValueEnumConst(wireName: r'to')
  static const ActivityFieldDto to = _$to;

  static Serializer<ActivityFieldDto> get serializer =>
      _$activityFieldDtoSerializer;

  const ActivityFieldDto._(String name) : super(name);

  static BuiltSet<ActivityFieldDto> get values => _$values;
  static ActivityFieldDto valueOf(String name) => _$valueOf(name);
}

/// Optionally, enum_class can generate a mixin to go with your enum for use
/// with Angular. It exposes your enum constants as getters. So, if you mix it
/// in to your Dart component class, the values become available to the
/// corresponding Angular template.
///
/// Trigger mixin generation by writing a line like this one next to your enum.
abstract class ActivityFieldDtoMixin = Object with _$ActivityFieldDtoMixin;
