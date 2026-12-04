//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'currency_response.g.dart';

/// CurrencyResponse
///
/// Properties:
/// * [code] - ISO 4217 code.
/// * [minorUnits] - Decimals of the minor unit: amounts are sent in units of 10^-minorUnits (EUR 2, JPY 0, KWD 3).
@BuiltValue()
abstract class CurrencyResponse
    implements Built<CurrencyResponse, CurrencyResponseBuilder> {
  /// ISO 4217 code.
  @BuiltValueField(wireName: r'code')
  String get code;

  /// Decimals of the minor unit: amounts are sent in units of 10^-minorUnits (EUR 2, JPY 0, KWD 3).
  @BuiltValueField(wireName: r'minorUnits')
  int get minorUnits;

  CurrencyResponse._();

  factory CurrencyResponse([void updates(CurrencyResponseBuilder b)]) =
      _$CurrencyResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CurrencyResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CurrencyResponse> get serializer =>
      _$CurrencyResponseSerializer();
}

class _$CurrencyResponseSerializer
    implements PrimitiveSerializer<CurrencyResponse> {
  @override
  final Iterable<Type> types = const [CurrencyResponse, _$CurrencyResponse];

  @override
  final String wireName = r'CurrencyResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CurrencyResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'code';
    yield serializers.serialize(
      object.code,
      specifiedType: const FullType(String),
    );
    yield r'minorUnits';
    yield serializers.serialize(
      object.minorUnits,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    CurrencyResponse object, {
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
    required CurrencyResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'code':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.code = valueDes;
          break;
        case r'minorUnits':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.minorUnits = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CurrencyResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CurrencyResponseBuilder();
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
