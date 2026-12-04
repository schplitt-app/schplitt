//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'transfer_response.g.dart';

/// A payment that settles (part of) the balances.
///
/// Properties:
/// * [fromMemberId]
/// * [toMemberId]
/// * [amount] - In minor units of the base currency.
@BuiltValue()
abstract class TransferResponse
    implements Built<TransferResponse, TransferResponseBuilder> {
  @BuiltValueField(wireName: r'fromMemberId')
  String get fromMemberId;

  @BuiltValueField(wireName: r'toMemberId')
  String get toMemberId;

  /// In minor units of the base currency.
  @BuiltValueField(wireName: r'amount')
  int get amount;

  TransferResponse._();

  factory TransferResponse([void updates(TransferResponseBuilder b)]) =
      _$TransferResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(TransferResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<TransferResponse> get serializer =>
      _$TransferResponseSerializer();
}

class _$TransferResponseSerializer
    implements PrimitiveSerializer<TransferResponse> {
  @override
  final Iterable<Type> types = const [TransferResponse, _$TransferResponse];

  @override
  final String wireName = r'TransferResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    TransferResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'fromMemberId';
    yield serializers.serialize(
      object.fromMemberId,
      specifiedType: const FullType(String),
    );
    yield r'toMemberId';
    yield serializers.serialize(
      object.toMemberId,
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
    TransferResponse object, {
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
    required TransferResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'fromMemberId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.fromMemberId = valueDes;
          break;
        case r'toMemberId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.toMemberId = valueDes;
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
  TransferResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = TransferResponseBuilder();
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
