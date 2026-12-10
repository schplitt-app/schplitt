//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/remove_member_mutation.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'mutation_request_one_of11.g.dart';

/// MutationRequestOneOf11
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [memberId]
/// * [version] - The version the removal is based on.
/// * [type]
@BuiltValue()
abstract class MutationRequestOneOf11
    implements
        RemoveMemberMutation,
        Built<MutationRequestOneOf11, MutationRequestOneOf11Builder> {
  @BuiltValueField(wireName: r'type')
  MutationRequestOneOf11TypeEnum get type;
  // enum typeEnum {  removeMember,  };

  MutationRequestOneOf11._();

  factory MutationRequestOneOf11([
    void updates(MutationRequestOneOf11Builder b),
  ]) = _$MutationRequestOneOf11;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MutationRequestOneOf11Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MutationRequestOneOf11> get serializer =>
      _$MutationRequestOneOf11Serializer();
}

class _$MutationRequestOneOf11Serializer
    implements PrimitiveSerializer<MutationRequestOneOf11> {
  @override
  final Iterable<Type> types = const [
    MutationRequestOneOf11,
    _$MutationRequestOneOf11,
  ];

  @override
  final String wireName = r'MutationRequestOneOf11';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MutationRequestOneOf11 object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'type';
    yield serializers.serialize(
      object.type,
      specifiedType: const FullType(MutationRequestOneOf11TypeEnum),
    );
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
    yield r'groupId';
    yield serializers.serialize(
      object.groupId,
      specifiedType: const FullType(String),
    );
    yield r'memberId';
    yield serializers.serialize(
      object.memberId,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf11 object, {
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
    required MutationRequestOneOf11Builder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.id = valueDes;
          break;
        case r'type':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(MutationRequestOneOf11TypeEnum),
          ) as MutationRequestOneOf11TypeEnum;
          result.type = valueDes;
          break;
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
          break;
        case r'groupId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.groupId = valueDes;
          break;
        case r'memberId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.memberId = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  MutationRequestOneOf11 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MutationRequestOneOf11Builder();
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

class MutationRequestOneOf11TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'removeMember')
  static const MutationRequestOneOf11TypeEnum removeMember =
      _$mutationRequestOneOf11TypeEnum_removeMember;

  static Serializer<MutationRequestOneOf11TypeEnum> get serializer =>
      _$mutationRequestOneOf11TypeEnumSerializer;

  const MutationRequestOneOf11TypeEnum._(String name) : super(name);

  static BuiltSet<MutationRequestOneOf11TypeEnum> get values =>
      _$mutationRequestOneOf11TypeEnumValues;
  static MutationRequestOneOf11TypeEnum valueOf(String name) =>
      _$mutationRequestOneOf11TypeEnumValueOf(name);
}
