//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'permissions.g.dart';

/// What members who are not owners may do; owners may always do all of it.
///
/// Properties:
/// * [membersCanInvite] - Create invite links.
/// * [membersCanManageMembers] - Add, rename and remove placeholders, and remove members who are not owners.
/// * [membersCanEditAllEntries] - Change and delete every expense and payment, not only those they created or paid.
@BuiltValue()
abstract class Permissions implements Built<Permissions, PermissionsBuilder> {
  /// Create invite links.
  @BuiltValueField(wireName: r'membersCanInvite')
  bool get membersCanInvite;

  /// Add, rename and remove placeholders, and remove members who are not owners.
  @BuiltValueField(wireName: r'membersCanManageMembers')
  bool get membersCanManageMembers;

  /// Change and delete every expense and payment, not only those they created or paid.
  @BuiltValueField(wireName: r'membersCanEditAllEntries')
  bool get membersCanEditAllEntries;

  Permissions._();

  factory Permissions([void updates(PermissionsBuilder b)]) = _$Permissions;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(PermissionsBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<Permissions> get serializer => _$PermissionsSerializer();
}

class _$PermissionsSerializer implements PrimitiveSerializer<Permissions> {
  @override
  final Iterable<Type> types = const [Permissions, _$Permissions];

  @override
  final String wireName = r'Permissions';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    Permissions object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'membersCanInvite';
    yield serializers.serialize(
      object.membersCanInvite,
      specifiedType: const FullType(bool),
    );
    yield r'membersCanManageMembers';
    yield serializers.serialize(
      object.membersCanManageMembers,
      specifiedType: const FullType(bool),
    );
    yield r'membersCanEditAllEntries';
    yield serializers.serialize(
      object.membersCanEditAllEntries,
      specifiedType: const FullType(bool),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    Permissions object, {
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
    required PermissionsBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'membersCanInvite':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.membersCanInvite = valueDes;
          break;
        case r'membersCanManageMembers':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.membersCanManageMembers = valueDes;
          break;
        case r'membersCanEditAllEntries':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.membersCanEditAllEntries = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  Permissions deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = PermissionsBuilder();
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
