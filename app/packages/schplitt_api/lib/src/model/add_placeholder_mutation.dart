//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/add_placeholder_request.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'add_placeholder_mutation.g.dart';

/// AddPlaceholderMutation
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [memberId]
/// * [member]
@BuiltValue(instantiable: false)
abstract class AddPlaceholderMutation {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'groupId')
  String get groupId;

  @BuiltValueField(wireName: r'memberId')
  String get memberId;

  @BuiltValueField(wireName: r'member')
  AddPlaceholderRequest get member;

  @BuiltValueSerializer(custom: true)
  static Serializer<AddPlaceholderMutation> get serializer =>
      _$AddPlaceholderMutationSerializer();
}

class _$AddPlaceholderMutationSerializer
    implements PrimitiveSerializer<AddPlaceholderMutation> {
  @override
  final Iterable<Type> types = const [AddPlaceholderMutation];

  @override
  final String wireName = r'AddPlaceholderMutation';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AddPlaceholderMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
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
    yield r'member';
    yield serializers.serialize(
      object.member,
      specifiedType: const FullType(AddPlaceholderRequest),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AddPlaceholderMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  AddPlaceholderMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($AddPlaceholderMutation),
    ) as $AddPlaceholderMutation;
  }
}

/// a concrete implementation of [AddPlaceholderMutation], since [AddPlaceholderMutation] is not instantiable
@BuiltValue(instantiable: true)
abstract class $AddPlaceholderMutation
    implements
        AddPlaceholderMutation,
        Built<$AddPlaceholderMutation, $AddPlaceholderMutationBuilder> {
  $AddPlaceholderMutation._();

  factory $AddPlaceholderMutation([
    void Function($AddPlaceholderMutationBuilder)? updates,
  ]) = _$$AddPlaceholderMutation;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($AddPlaceholderMutationBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$AddPlaceholderMutation> get serializer =>
      _$$AddPlaceholderMutationSerializer();
}

class _$$AddPlaceholderMutationSerializer
    implements PrimitiveSerializer<$AddPlaceholderMutation> {
  @override
  final Iterable<Type> types = const [
    $AddPlaceholderMutation,
    _$$AddPlaceholderMutation,
  ];

  @override
  final String wireName = r'$AddPlaceholderMutation';

  @override
  Object serialize(
    Serializers serializers,
    $AddPlaceholderMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(AddPlaceholderMutation),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required AddPlaceholderMutationBuilder result,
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
        case r'member':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(AddPlaceholderRequest),
          ) as AddPlaceholderRequest;
          result.member.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  $AddPlaceholderMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $AddPlaceholderMutationBuilder();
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
