//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/member_role.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'member_snapshot_response.g.dart';

/// A member as they were: a placeholder's name or the user's name then.
///
/// Properties:
/// * [name]
/// * [role]
/// * [placeholder]
@BuiltValue(instantiable: false)
abstract class MemberSnapshotResponse {
  @BuiltValueField(wireName: r'name')
  String get name;

  @BuiltValueField(wireName: r'role')
  MemberRole get role;
  // enum roleEnum {  owner,  member,  };

  @BuiltValueField(wireName: r'placeholder')
  bool get placeholder;

  @BuiltValueSerializer(custom: true)
  static Serializer<MemberSnapshotResponse> get serializer =>
      _$MemberSnapshotResponseSerializer();
}

class _$MemberSnapshotResponseSerializer
    implements PrimitiveSerializer<MemberSnapshotResponse> {
  @override
  final Iterable<Type> types = const [MemberSnapshotResponse];

  @override
  final String wireName = r'MemberSnapshotResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MemberSnapshotResponse object, {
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
  }

  @override
  Object serialize(
    Serializers serializers,
    MemberSnapshotResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  @override
  MemberSnapshotResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(
      serialized,
      specifiedType: FullType($MemberSnapshotResponse),
    ) as $MemberSnapshotResponse;
  }
}

/// a concrete implementation of [MemberSnapshotResponse], since [MemberSnapshotResponse] is not instantiable
@BuiltValue(instantiable: true)
abstract class $MemberSnapshotResponse
    implements
        MemberSnapshotResponse,
        Built<$MemberSnapshotResponse, $MemberSnapshotResponseBuilder> {
  $MemberSnapshotResponse._();

  factory $MemberSnapshotResponse([
    void Function($MemberSnapshotResponseBuilder)? updates,
  ]) = _$$MemberSnapshotResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($MemberSnapshotResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$MemberSnapshotResponse> get serializer =>
      _$$MemberSnapshotResponseSerializer();
}

class _$$MemberSnapshotResponseSerializer
    implements PrimitiveSerializer<$MemberSnapshotResponse> {
  @override
  final Iterable<Type> types = const [
    $MemberSnapshotResponse,
    _$$MemberSnapshotResponse,
  ];

  @override
  final String wireName = r'$MemberSnapshotResponse';

  @override
  Object serialize(
    Serializers serializers,
    $MemberSnapshotResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(
      object,
      specifiedType: FullType(MemberSnapshotResponse),
    )!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required MemberSnapshotResponseBuilder result,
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
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  $MemberSnapshotResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $MemberSnapshotResponseBuilder();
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
