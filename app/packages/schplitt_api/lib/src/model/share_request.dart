//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'share_request.g.dart';

/// A participant of an expense.
///
/// Properties:
/// * [memberId]
/// * [value] - Required unless the split is `equal`, where it must be left out; see `SplitMethod`.
@BuiltValue()
abstract class ShareRequest
    implements Built<ShareRequest, ShareRequestBuilder> {
  @BuiltValueField(wireName: r'memberId')
  String get memberId;

  /// Required unless the split is `equal`, where it must be left out; see `SplitMethod`.
  @BuiltValueField(wireName: r'value')
  int? get value;

  ShareRequest._();

  factory ShareRequest([void updates(ShareRequestBuilder b)]) = _$ShareRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ShareRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ShareRequest> get serializer => _$ShareRequestSerializer();
}

class _$ShareRequestSerializer implements PrimitiveSerializer<ShareRequest> {
  @override
  final Iterable<Type> types = const [ShareRequest, _$ShareRequest];

  @override
  final String wireName = r'ShareRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ShareRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'memberId';
    yield serializers.serialize(
      object.memberId,
      specifiedType: const FullType(String),
    );
    if (object.value != null) {
      yield r'value';
      yield serializers.serialize(
        object.value,
        specifiedType: const FullType.nullable(int),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    ShareRequest object, {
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
    required ShareRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'memberId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.memberId = valueDes;
          break;
        case r'value':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(int),
          ) as int?;
          if (valueDes == null) continue;
          result.value = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ShareRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ShareRequestBuilder();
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
