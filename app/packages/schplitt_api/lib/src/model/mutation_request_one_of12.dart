//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/restore_category_mutation.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'mutation_request_one_of12.g.dart';

/// MutationRequestOneOf12
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [categoryId]
/// * [type]
@BuiltValue()
abstract class MutationRequestOneOf12
    implements
        RestoreCategoryMutation,
        Built<MutationRequestOneOf12, MutationRequestOneOf12Builder> {
  @BuiltValueField(wireName: r'type')
  MutationRequestOneOf12TypeEnum get type;
  // enum typeEnum {  restoreCategory,  };

  MutationRequestOneOf12._();

  factory MutationRequestOneOf12([
    void updates(MutationRequestOneOf12Builder b),
  ]) = _$MutationRequestOneOf12;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MutationRequestOneOf12Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MutationRequestOneOf12> get serializer =>
      _$MutationRequestOneOf12Serializer();
}

class _$MutationRequestOneOf12Serializer
    implements PrimitiveSerializer<MutationRequestOneOf12> {
  @override
  final Iterable<Type> types = const [
    MutationRequestOneOf12,
    _$MutationRequestOneOf12,
  ];

  @override
  final String wireName = r'MutationRequestOneOf12';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MutationRequestOneOf12 object, {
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
      specifiedType: const FullType(MutationRequestOneOf12TypeEnum),
    );
    yield r'categoryId';
    yield serializers.serialize(
      object.categoryId,
      specifiedType: const FullType(String),
    );
    yield r'groupId';
    yield serializers.serialize(
      object.groupId,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf12 object, {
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
    required MutationRequestOneOf12Builder result,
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
            specifiedType: const FullType(MutationRequestOneOf12TypeEnum),
          ) as MutationRequestOneOf12TypeEnum;
          result.type = valueDes;
          break;
        case r'categoryId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.categoryId = valueDes;
          break;
        case r'groupId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.groupId = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  MutationRequestOneOf12 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MutationRequestOneOf12Builder();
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

class MutationRequestOneOf12TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'restoreCategory')
  static const MutationRequestOneOf12TypeEnum restoreCategory =
      _$mutationRequestOneOf12TypeEnum_restoreCategory;

  static Serializer<MutationRequestOneOf12TypeEnum> get serializer =>
      _$mutationRequestOneOf12TypeEnumSerializer;

  const MutationRequestOneOf12TypeEnum._(String name) : super(name);

  static BuiltSet<MutationRequestOneOf12TypeEnum> get values =>
      _$mutationRequestOneOf12TypeEnumValues;
  static MutationRequestOneOf12TypeEnum valueOf(String name) =>
      _$mutationRequestOneOf12TypeEnumValueOf(name);
}
