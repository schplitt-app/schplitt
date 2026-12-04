//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'activity_member_response.g.dart';

/// A member a page names, with their current name.
///
/// Properties:
/// * [id]
/// * [displayName] - A placeholder's own name, or the name from the user's account.
/// * [removed] - Left or was removed.
@BuiltValue()
abstract class ActivityMemberResponse
    implements Built<ActivityMemberResponse, ActivityMemberResponseBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  /// A placeholder's own name, or the name from the user's account.
  @BuiltValueField(wireName: r'displayName')
  String get displayName;

  /// Left or was removed.
  @BuiltValueField(wireName: r'removed')
  bool get removed;

  ActivityMemberResponse._();

  factory ActivityMemberResponse([
    void updates(ActivityMemberResponseBuilder b),
  ]) = _$ActivityMemberResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ActivityMemberResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ActivityMemberResponse> get serializer =>
      _$ActivityMemberResponseSerializer();
}

class _$ActivityMemberResponseSerializer
    implements PrimitiveSerializer<ActivityMemberResponse> {
  @override
  final Iterable<Type> types = const [
    ActivityMemberResponse,
    _$ActivityMemberResponse,
  ];

  @override
  final String wireName = r'ActivityMemberResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ActivityMemberResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'displayName';
    yield serializers.serialize(
      object.displayName,
      specifiedType: const FullType(String),
    );
    yield r'removed';
    yield serializers.serialize(
      object.removed,
      specifiedType: const FullType(bool),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    ActivityMemberResponse object, {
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
    required ActivityMemberResponseBuilder result,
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
        case r'displayName':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.displayName = valueDes;
          break;
        case r'removed':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.removed = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ActivityMemberResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ActivityMemberResponseBuilder();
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
