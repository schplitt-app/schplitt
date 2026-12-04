//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'split_method.g.dart';

/// How an expense is split among its participants.
class SplitMethod extends EnumClass {
  @BuiltValueEnumConst(wireName: r'equal')
  static const SplitMethod equal = _$equal;
  @BuiltValueEnumConst(wireName: r'shares')
  static const SplitMethod shares = _$shares;
  @BuiltValueEnumConst(wireName: r'percent')
  static const SplitMethod percent = _$percent;
  @BuiltValueEnumConst(wireName: r'exact')
  static const SplitMethod exact = _$exact;

  static Serializer<SplitMethod> get serializer => _$splitMethodSerializer;

  const SplitMethod._(String name) : super(name);

  static BuiltSet<SplitMethod> get values => _$values;
  static SplitMethod valueOf(String name) => _$valueOf(name);
}

/// Optionally, enum_class can generate a mixin to go with your enum for use
/// with Angular. It exposes your enum constants as getters. So, if you mix it
/// in to your Dart component class, the values become available to the
/// corresponding Angular template.
///
/// Trigger mixin generation by writing a line like this one next to your enum.
abstract class SplitMethodMixin = Object with _$SplitMethodMixin;
