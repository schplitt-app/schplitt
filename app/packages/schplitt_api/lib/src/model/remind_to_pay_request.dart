//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'remind_to_pay_request.g.dart';

/// RemindToPayRequest
///
/// Properties:
/// * [memberId] - A member who pays the user in the settlement. Without it, every member who pays in the settlement is reminded, except the user.
@BuiltValue()
abstract class RemindToPayRequest
    implements Built<RemindToPayRequest, RemindToPayRequestBuilder> {
  /// A member who pays the user in the settlement. Without it, every member who pays in the settlement is reminded, except the user.
  @BuiltValueField(wireName: r'memberId')
  String? get memberId;

  RemindToPayRequest._();

  factory RemindToPayRequest([void updates(RemindToPayRequestBuilder b)]) =
      _$RemindToPayRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(RemindToPayRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<RemindToPayRequest> get serializer =>
      _$RemindToPayRequestSerializer();
}

class _$RemindToPayRequestSerializer
    implements PrimitiveSerializer<RemindToPayRequest> {
  @override
  final Iterable<Type> types = const [RemindToPayRequest, _$RemindToPayRequest];

  @override
  final String wireName = r'RemindToPayRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    RemindToPayRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    if (object.memberId != null) {
      yield r'memberId';
      yield serializers.serialize(
        object.memberId,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    RemindToPayRequest object, {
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
    required RemindToPayRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'memberId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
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
  RemindToPayRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = RemindToPayRequestBuilder();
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
