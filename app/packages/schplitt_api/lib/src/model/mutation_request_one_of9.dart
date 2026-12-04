//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/add_placeholder_mutation.dart';
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/add_placeholder_request.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'mutation_request_one_of9.g.dart';

/// MutationRequestOneOf9
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [memberId]
/// * [member]
/// * [type]
@BuiltValue()
abstract class MutationRequestOneOf9
    implements
        AddPlaceholderMutation,
        Built<MutationRequestOneOf9, MutationRequestOneOf9Builder> {
  @BuiltValueField(wireName: r'type')
  MutationRequestOneOf9TypeEnum get type;
  // enum typeEnum {  addPlaceholder,  };

  MutationRequestOneOf9._();

  factory MutationRequestOneOf9([
    void updates(MutationRequestOneOf9Builder b),
  ]) = _$MutationRequestOneOf9;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MutationRequestOneOf9Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MutationRequestOneOf9> get serializer =>
      _$MutationRequestOneOf9Serializer();
}

class _$MutationRequestOneOf9Serializer
    implements PrimitiveSerializer<MutationRequestOneOf9> {
  @override
  final Iterable<Type> types = const [
    MutationRequestOneOf9,
    _$MutationRequestOneOf9,
  ];

  @override
  final String wireName = r'MutationRequestOneOf9';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MutationRequestOneOf9 object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'member';
    yield serializers.serialize(
      object.member,
      specifiedType: const FullType(AddPlaceholderRequest),
    );
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'type';
    yield serializers.serialize(
      object.type,
      specifiedType: const FullType(MutationRequestOneOf9TypeEnum),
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
    MutationRequestOneOf9 object, {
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
    required MutationRequestOneOf9Builder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'member':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(AddPlaceholderRequest),
          ) as AddPlaceholderRequest;
          result.member.replace(valueDes);
          break;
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
            specifiedType: const FullType(MutationRequestOneOf9TypeEnum),
          ) as MutationRequestOneOf9TypeEnum;
          result.type = valueDes;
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
  MutationRequestOneOf9 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MutationRequestOneOf9Builder();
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

class MutationRequestOneOf9TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'addPlaceholder')
  static const MutationRequestOneOf9TypeEnum addPlaceholder =
      _$mutationRequestOneOf9TypeEnum_addPlaceholder;

  static Serializer<MutationRequestOneOf9TypeEnum> get serializer =>
      _$mutationRequestOneOf9TypeEnumSerializer;

  const MutationRequestOneOf9TypeEnum._(String name) : super(name);

  static BuiltSet<MutationRequestOneOf9TypeEnum> get values =>
      _$mutationRequestOneOf9TypeEnumValues;
  static MutationRequestOneOf9TypeEnum valueOf(String name) =>
      _$mutationRequestOneOf9TypeEnumValueOf(name);
}
