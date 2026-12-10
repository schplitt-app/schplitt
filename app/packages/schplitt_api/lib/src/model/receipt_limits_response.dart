//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'receipt_limits_response.g.dart';

/// ReceiptLimitsResponse
///
/// Properties:
/// * [maxBytes] - The largest file the server takes, in bytes (`RECEIPT_MAX_BYTES`); larger ones get 413 `receipt_too_large`.
/// * [maxPerExpense] - Most receipts of one expense; more get 409 `too_many_receipts`.
/// * [uploadsPerHour] - Most receipts a user may add within an hour, deleted ones included (`RECEIPT_UPLOADS_PER_HOUR`); more get 429 `too_many_uploads`. Absent if there is no such limit.
@BuiltValue()
abstract class ReceiptLimitsResponse
    implements Built<ReceiptLimitsResponse, ReceiptLimitsResponseBuilder> {
  /// The largest file the server takes, in bytes (`RECEIPT_MAX_BYTES`); larger ones get 413 `receipt_too_large`.
  @BuiltValueField(wireName: r'maxBytes')
  int get maxBytes;

  /// Most receipts of one expense; more get 409 `too_many_receipts`.
  @BuiltValueField(wireName: r'maxPerExpense')
  int get maxPerExpense;

  /// Most receipts a user may add within an hour, deleted ones included (`RECEIPT_UPLOADS_PER_HOUR`); more get 429 `too_many_uploads`. Absent if there is no such limit.
  @BuiltValueField(wireName: r'uploadsPerHour')
  int? get uploadsPerHour;

  ReceiptLimitsResponse._();

  factory ReceiptLimitsResponse([
    void updates(ReceiptLimitsResponseBuilder b),
  ]) = _$ReceiptLimitsResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ReceiptLimitsResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ReceiptLimitsResponse> get serializer =>
      _$ReceiptLimitsResponseSerializer();
}

class _$ReceiptLimitsResponseSerializer
    implements PrimitiveSerializer<ReceiptLimitsResponse> {
  @override
  final Iterable<Type> types = const [
    ReceiptLimitsResponse,
    _$ReceiptLimitsResponse,
  ];

  @override
  final String wireName = r'ReceiptLimitsResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ReceiptLimitsResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'maxBytes';
    yield serializers.serialize(
      object.maxBytes,
      specifiedType: const FullType(int),
    );
    yield r'maxPerExpense';
    yield serializers.serialize(
      object.maxPerExpense,
      specifiedType: const FullType(int),
    );
    if (object.uploadsPerHour != null) {
      yield r'uploadsPerHour';
      yield serializers.serialize(
        object.uploadsPerHour,
        specifiedType: const FullType.nullable(int),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    ReceiptLimitsResponse object, {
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
    required ReceiptLimitsResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'maxBytes':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.maxBytes = valueDes;
          break;
        case r'maxPerExpense':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.maxPerExpense = valueDes;
          break;
        case r'uploadsPerHour':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(int),
          ) as int?;
          if (valueDes == null) continue;
          result.uploadsPerHour = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ReceiptLimitsResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ReceiptLimitsResponseBuilder();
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
