//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'remove_member_mutation.g.dart';

/// Removes a member, as `removeMember`; the app sends it when it uploads a local group from which a placeholder was removed.
///
/// Properties:
/// * [id]
/// * [groupId]
/// * [memberId]
/// * [version] - The version the removal is based on.
@BuiltValue(instantiable: false)
abstract class RemoveMemberMutation {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'groupId')
  String get groupId;

  @BuiltValueField(wireName: r'memberId')
  String get memberId;

  /// The version the removal is based on.
  @BuiltValueField(wireName: r'version')
  int get version;

  @BuiltValueSerializer(custom: true)
  static Serializer<RemoveMemberMutation> get serializer =>
      _$RemoveMemberMutationSerializer();
}

class _$RemoveMemberMutationSerializer
    implements PrimitiveSerializer<RemoveMemberMutation> {
  @override
  final Iterable<Type> types = const [RemoveMemberMutation];

  @override
  final String wireName = r'RemoveMemberMutation';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    RemoveMemberMutation object, {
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
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    RemoveMemberMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  RemoveMemberMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($RemoveMemberMutation),
    ) as $RemoveMemberMutation;
  }
}

/// a concrete implementation of [RemoveMemberMutation], since [RemoveMemberMutation] is not instantiable
@BuiltValue(instantiable: true)
abstract class $RemoveMemberMutation
    implements
        RemoveMemberMutation,
        Built<$RemoveMemberMutation, $RemoveMemberMutationBuilder> {
  $RemoveMemberMutation._();

  factory $RemoveMemberMutation([
    void Function($RemoveMemberMutationBuilder)? updates,
  ]) = _$$RemoveMemberMutation;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($RemoveMemberMutationBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$RemoveMemberMutation> get serializer =>
      _$$RemoveMemberMutationSerializer();
}

class _$$RemoveMemberMutationSerializer
    implements PrimitiveSerializer<$RemoveMemberMutation> {
  @override
  final Iterable<Type> types = const [
    $RemoveMemberMutation,
    _$$RemoveMemberMutation,
  ];

  @override
  final String wireName = r'$RemoveMemberMutation';

  @override
  Object serialize(
    Serializers serializers,
    $RemoveMemberMutation object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(RemoveMemberMutation),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required RemoveMemberMutationBuilder result,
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
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  $RemoveMemberMutation deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $RemoveMemberMutationBuilder();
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
