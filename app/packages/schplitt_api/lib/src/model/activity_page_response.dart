//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/activity_response.dart';
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/activity_member_response.dart';
import 'package:schplitt_api/src/model/category_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'activity_page_response.g.dart';

/// A page of the activity log, with everyone and every category it names.
///
/// Properties:
/// * [activities] - Newest first.
/// * [nextCursor] - Pass it as `cursor` to get the next page; `null` on the last one.
/// * [members] - The actors and the members in the snapshots, including those who left, which the group itself no longer lists.
/// * [categories] - The categories in the snapshots, including deleted ones.
@BuiltValue()
abstract class ActivityPageResponse
    implements Built<ActivityPageResponse, ActivityPageResponseBuilder> {
  /// Newest first.
  @BuiltValueField(wireName: r'activities')
  BuiltList<ActivityResponse> get activities;

  /// Pass it as `cursor` to get the next page; `null` on the last one.
  @BuiltValueField(wireName: r'nextCursor')
  String? get nextCursor;

  /// The actors and the members in the snapshots, including those who left, which the group itself no longer lists.
  @BuiltValueField(wireName: r'members')
  BuiltList<ActivityMemberResponse> get members;

  /// The categories in the snapshots, including deleted ones.
  @BuiltValueField(wireName: r'categories')
  BuiltList<CategoryResponse> get categories;

  ActivityPageResponse._();

  factory ActivityPageResponse([void updates(ActivityPageResponseBuilder b)]) =
      _$ActivityPageResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ActivityPageResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ActivityPageResponse> get serializer =>
      _$ActivityPageResponseSerializer();
}

class _$ActivityPageResponseSerializer
    implements PrimitiveSerializer<ActivityPageResponse> {
  @override
  final Iterable<Type> types = const [
    ActivityPageResponse,
    _$ActivityPageResponse,
  ];

  @override
  final String wireName = r'ActivityPageResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ActivityPageResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'activities';
    yield serializers.serialize(
      object.activities,
      specifiedType: const FullType(BuiltList, [FullType(ActivityResponse)]),
    );
    if (object.nextCursor != null) {
      yield r'nextCursor';
      yield serializers.serialize(
        object.nextCursor,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'members';
    yield serializers.serialize(
      object.members,
      specifiedType: const FullType(BuiltList, [
        FullType(ActivityMemberResponse),
      ]),
    );
    yield r'categories';
    yield serializers.serialize(
      object.categories,
      specifiedType: const FullType(BuiltList, [FullType(CategoryResponse)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    ActivityPageResponse object, {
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
    required ActivityPageResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'activities':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(ActivityResponse),
            ]),
          ) as BuiltList<ActivityResponse>;
          result.activities.replace(valueDes);
          break;
        case r'nextCursor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.nextCursor = valueDes;
          break;
        case r'members':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(ActivityMemberResponse),
            ]),
          ) as BuiltList<ActivityMemberResponse>;
          result.members.replace(valueDes);
          break;
        case r'categories':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(CategoryResponse),
            ]),
          ) as BuiltList<CategoryResponse>;
          result.categories.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ActivityPageResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ActivityPageResponseBuilder();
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
