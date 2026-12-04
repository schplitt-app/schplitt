//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'share_response.g.dart';

/// A participant's share of an expense.
///
/// Properties:
/// * [memberId]
/// * [value] - What was entered for the member; `null` for an equal split.
/// * [amount] - The member's share in minor units of the expense's currency.
/// * [baseAmount] - The member's share in minor units of the group's base currency.
@BuiltValue()
abstract class ShareResponse
    implements Built<ShareResponse, ShareResponseBuilder> {
  @BuiltValueField(wireName: r'memberId')
  String get memberId;

  /// What was entered for the member; `null` for an equal split.
  @BuiltValueField(wireName: r'value')
  int? get value;

  /// The member's share in minor units of the expense's currency.
  @BuiltValueField(wireName: r'amount')
  int get amount;

  /// The member's share in minor units of the group's base currency.
  @BuiltValueField(wireName: r'baseAmount')
  int get baseAmount;

  ShareResponse._();

  factory ShareResponse([void updates(ShareResponseBuilder b)]) =
      _$ShareResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ShareResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ShareResponse> get serializer =>
      _$ShareResponseSerializer();
}

class _$ShareResponseSerializer implements PrimitiveSerializer<ShareResponse> {
  @override
  final Iterable<Type> types = const [ShareResponse, _$ShareResponse];

  @override
  final String wireName = r'ShareResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ShareResponse object, {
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
    yield r'amount';
    yield serializers.serialize(
      object.amount,
      specifiedType: const FullType(int),
    );
    yield r'baseAmount';
    yield serializers.serialize(
      object.baseAmount,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    ShareResponse object, {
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
    required ShareResponseBuilder result,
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
        case r'amount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.amount = valueDes;
          break;
        case r'baseAmount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.baseAmount = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ShareResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ShareResponseBuilder();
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
