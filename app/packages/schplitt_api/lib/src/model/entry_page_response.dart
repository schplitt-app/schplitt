//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/entry_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'entry_page_response.g.dart';

/// A page of a group's expenses and payments.
///
/// Properties:
/// * [entries] - Newest first: by date, then by ID.
/// * [nextCursor] - Pass it as `cursor` with the same filters to get the next page; `null` on the last one.
@BuiltValue()
abstract class EntryPageResponse
    implements Built<EntryPageResponse, EntryPageResponseBuilder> {
  /// Newest first: by date, then by ID.
  @BuiltValueField(wireName: r'entries')
  BuiltList<EntryResponse> get entries;

  /// Pass it as `cursor` with the same filters to get the next page; `null` on the last one.
  @BuiltValueField(wireName: r'nextCursor')
  String? get nextCursor;

  EntryPageResponse._();

  factory EntryPageResponse([void updates(EntryPageResponseBuilder b)]) =
      _$EntryPageResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(EntryPageResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<EntryPageResponse> get serializer =>
      _$EntryPageResponseSerializer();
}

class _$EntryPageResponseSerializer
    implements PrimitiveSerializer<EntryPageResponse> {
  @override
  final Iterable<Type> types = const [EntryPageResponse, _$EntryPageResponse];

  @override
  final String wireName = r'EntryPageResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    EntryPageResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'entries';
    yield serializers.serialize(
      object.entries,
      specifiedType: const FullType(BuiltList, [FullType(EntryResponse)]),
    );
    if (object.nextCursor != null) {
      yield r'nextCursor';
      yield serializers.serialize(
        object.nextCursor,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    EntryPageResponse object, {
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
    required EntryPageResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'entries':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(EntryResponse)]),
          ) as BuiltList<EntryResponse>;
          result.entries.replace(valueDes);
          break;
        case r'nextCursor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.nextCursor = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  EntryPageResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = EntryPageResponseBuilder();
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
