//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/member_role.dart';
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/member_snapshot_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'snapshot_response_one_of1.g.dart';

/// SnapshotResponseOneOf1
///
/// Properties:
/// * [name]
/// * [role]
/// * [placeholder]
/// * [type]
@BuiltValue()
abstract class SnapshotResponseOneOf1
    implements
        MemberSnapshotResponse,
        Built<SnapshotResponseOneOf1, SnapshotResponseOneOf1Builder> {
  @BuiltValueField(wireName: r'type')
  SnapshotResponseOneOf1TypeEnum get type;
  // enum typeEnum {  member,  };

  SnapshotResponseOneOf1._();

  factory SnapshotResponseOneOf1([
    void updates(SnapshotResponseOneOf1Builder b),
  ]) = _$SnapshotResponseOneOf1;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SnapshotResponseOneOf1Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SnapshotResponseOneOf1> get serializer =>
      _$SnapshotResponseOneOf1Serializer();
}

class _$SnapshotResponseOneOf1Serializer
    implements PrimitiveSerializer<SnapshotResponseOneOf1> {
  @override
  final Iterable<Type> types = const [
    SnapshotResponseOneOf1,
    _$SnapshotResponseOneOf1,
  ];

  @override
  final String wireName = r'SnapshotResponseOneOf1';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SnapshotResponseOneOf1 object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'name';
    yield serializers.serialize(
      object.name,
      specifiedType: const FullType(String),
    );
    yield r'role';
    yield serializers.serialize(
      object.role,
      specifiedType: const FullType(MemberRole),
    );
    yield r'placeholder';
    yield serializers.serialize(
      object.placeholder,
      specifiedType: const FullType(bool),
    );
    yield r'type';
    yield serializers.serialize(
      object.type,
      specifiedType: const FullType(SnapshotResponseOneOf1TypeEnum),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SnapshotResponseOneOf1 object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SnapshotResponseOneOf1Builder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'name':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.name = valueDes;
          break;
        case r'role':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(MemberRole),
          ) as MemberRole;
          result.role = valueDes;
          break;
        case r'placeholder':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.placeholder = valueDes;
          break;
        case r'type':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SnapshotResponseOneOf1TypeEnum),
          ) as SnapshotResponseOneOf1TypeEnum;
          result.type = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SnapshotResponseOneOf1 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SnapshotResponseOneOf1Builder();
    final serializedList = (serialized as Iterable<Object?>).toList();
    final unhandled = <Object?>[];
    _deserializeProperties(
      serializers,
      serialized,
      specifiedType: specifiedType,
      serializedList: serializedList,
      unhandled: unhandled,
      result: result,
    );
    return result.build();
  }
}

class SnapshotResponseOneOf1TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'member')
  static const SnapshotResponseOneOf1TypeEnum member =
      _$snapshotResponseOneOf1TypeEnum_member;

  static Serializer<SnapshotResponseOneOf1TypeEnum> get serializer =>
      _$snapshotResponseOneOf1TypeEnumSerializer;

  const SnapshotResponseOneOf1TypeEnum._(String name) : super(name);

  static BuiltSet<SnapshotResponseOneOf1TypeEnum> get values =>
      _$snapshotResponseOneOf1TypeEnumValues;
  static SnapshotResponseOneOf1TypeEnum valueOf(String name) =>
      _$snapshotResponseOneOf1TypeEnumValueOf(name);
}
