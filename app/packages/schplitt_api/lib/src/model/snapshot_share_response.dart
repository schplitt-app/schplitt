//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'snapshot_share_response.g.dart';

/// SnapshotShareResponse
///
/// Properties:
/// * [memberId]
/// * [amount] - In minor units of the expense's currency.
/// * [value] - What was entered; `null` for an equal split.
@BuiltValue()
abstract class SnapshotShareResponse
    implements Built<SnapshotShareResponse, SnapshotShareResponseBuilder> {
  @BuiltValueField(wireName: r'memberId')
  String get memberId;

  /// In minor units of the expense's currency.
  @BuiltValueField(wireName: r'amount')
  int get amount;

  /// What was entered; `null` for an equal split.
  @BuiltValueField(wireName: r'value')
  int? get value;

  SnapshotShareResponse._();

  factory SnapshotShareResponse([
    void updates(SnapshotShareResponseBuilder b),
  ]) = _$SnapshotShareResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SnapshotShareResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SnapshotShareResponse> get serializer =>
      _$SnapshotShareResponseSerializer();
}

class _$SnapshotShareResponseSerializer
    implements PrimitiveSerializer<SnapshotShareResponse> {
  @override
  final Iterable<Type> types = const [
    SnapshotShareResponse,
    _$SnapshotShareResponse,
  ];

  @override
  final String wireName = r'SnapshotShareResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SnapshotShareResponse object, {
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
    SnapshotShareResponse object, {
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
    required SnapshotShareResponseBuilder result,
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
  SnapshotShareResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SnapshotShareResponseBuilder();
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
