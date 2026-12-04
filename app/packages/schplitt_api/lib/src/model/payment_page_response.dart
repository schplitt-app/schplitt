//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/payment_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'payment_page_response.g.dart';

/// A page of a group's payments.
///
/// Properties:
/// * [payments] - Newest first: by `paidOn`, then by ID.
/// * [nextCursor] - Pass it as `cursor` to get the next page; `null` on the last one.
@BuiltValue()
abstract class PaymentPageResponse
    implements Built<PaymentPageResponse, PaymentPageResponseBuilder> {
  /// Newest first: by `paidOn`, then by ID.
  @BuiltValueField(wireName: r'payments')
  BuiltList<PaymentResponse> get payments;

  /// Pass it as `cursor` to get the next page; `null` on the last one.
  @BuiltValueField(wireName: r'nextCursor')
  String? get nextCursor;

  PaymentPageResponse._();

  factory PaymentPageResponse([void updates(PaymentPageResponseBuilder b)]) =
      _$PaymentPageResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(PaymentPageResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<PaymentPageResponse> get serializer =>
      _$PaymentPageResponseSerializer();
}

class _$PaymentPageResponseSerializer
    implements PrimitiveSerializer<PaymentPageResponse> {
  @override
  final Iterable<Type> types = const [
    PaymentPageResponse,
    _$PaymentPageResponse,
  ];

  @override
  final String wireName = r'PaymentPageResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    PaymentPageResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'payments';
    yield serializers.serialize(
      object.payments,
      specifiedType: const FullType(BuiltList, [FullType(PaymentResponse)]),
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
    PaymentPageResponse object, {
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
    required PaymentPageResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'payments':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [
              FullType(PaymentResponse),
            ]),
          ) as BuiltList<PaymentResponse>;
          result.payments.replace(valueDes);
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
  PaymentPageResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = PaymentPageResponseBuilder();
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
