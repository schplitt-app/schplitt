//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'snapshot_payer_response.g.dart';

/// SnapshotPayerResponse
///
/// Properties:
/// * [memberId]
/// * [amount] - In minor units of the expense's currency.
@BuiltValue()
abstract class SnapshotPayerResponse
    implements Built<SnapshotPayerResponse, SnapshotPayerResponseBuilder> {
  @BuiltValueField(wireName: r'memberId')
  String get memberId;

  /// In minor units of the expense's currency.
  @BuiltValueField(wireName: r'amount')
  int get amount;

  SnapshotPayerResponse._();

  factory SnapshotPayerResponse([
    void updates(SnapshotPayerResponseBuilder b),
  ]) = _$SnapshotPayerResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SnapshotPayerResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SnapshotPayerResponse> get serializer =>
      _$SnapshotPayerResponseSerializer();
}

class _$SnapshotPayerResponseSerializer
    implements PrimitiveSerializer<SnapshotPayerResponse> {
  @override
  final Iterable<Type> types = const [
    SnapshotPayerResponse,
    _$SnapshotPayerResponse,
  ];

  @override
  final String wireName = r'SnapshotPayerResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SnapshotPayerResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'memberId';
    yield serializers.serialize(
      object.memberId,
      specifiedType: const FullType(String),
    );
    yield r'amount';
    yield serializers.serialize(
      object.amount,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SnapshotPayerResponse object, {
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
    required SnapshotPayerResponseBuilder result,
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
        case r'amount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.amount = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SnapshotPayerResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SnapshotPayerResponseBuilder();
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
