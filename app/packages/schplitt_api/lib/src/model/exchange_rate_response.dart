//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/date.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'exchange_rate_response.g.dart';

/// ExchangeRateResponse
///
/// Properties:
/// * [from]
/// * [to]
/// * [rate] - How many units of `to` one unit of `from` is worth, as a decimal string with at most 10 decimal places; crossed through the euro.
/// * [publishedOn] - The day the ECB published the rate for: `date` or up to six days before, as the ECB publishes none on weekends and holidays.
@BuiltValue()
abstract class ExchangeRateResponse
    implements Built<ExchangeRateResponse, ExchangeRateResponseBuilder> {
  @BuiltValueField(wireName: r'from')
  String get from;

  @BuiltValueField(wireName: r'to')
  String get to;

  /// How many units of `to` one unit of `from` is worth, as a decimal string with at most 10 decimal places; crossed through the euro.
  @BuiltValueField(wireName: r'rate')
  String get rate;

  /// The day the ECB published the rate for: `date` or up to six days before, as the ECB publishes none on weekends and holidays.
  @BuiltValueField(wireName: r'publishedOn')
  Date get publishedOn;

  ExchangeRateResponse._();

  factory ExchangeRateResponse([void updates(ExchangeRateResponseBuilder b)]) =
      _$ExchangeRateResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ExchangeRateResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ExchangeRateResponse> get serializer =>
      _$ExchangeRateResponseSerializer();
}

class _$ExchangeRateResponseSerializer
    implements PrimitiveSerializer<ExchangeRateResponse> {
  @override
  final Iterable<Type> types = const [
    ExchangeRateResponse,
    _$ExchangeRateResponse,
  ];

  @override
  final String wireName = r'ExchangeRateResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ExchangeRateResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'from';
    yield serializers.serialize(
      object.from,
      specifiedType: const FullType(String),
    );
    yield r'to';
    yield serializers.serialize(
      object.to,
      specifiedType: const FullType(String),
    );
    yield r'rate';
    yield serializers.serialize(
      object.rate,
      specifiedType: const FullType(String),
    );
    yield r'publishedOn';
    yield serializers.serialize(
      object.publishedOn,
      specifiedType: const FullType(Date),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    ExchangeRateResponse object, {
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
    required ExchangeRateResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'from':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.from = valueDes;
          break;
        case r'to':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.to = valueDes;
          break;
        case r'rate':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.rate = valueDes;
          break;
        case r'publishedOn':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(Date),
          ) as Date;
          result.publishedOn = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ExchangeRateResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ExchangeRateResponseBuilder();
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
