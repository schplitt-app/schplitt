//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'member_sum_response.g.dart';

/// What one member paid for the expenses that counted, and their share.
///
/// Properties:
/// * [memberId] - May be a removed member.
/// * [paid] - The expenses this member paid, in minor units of the base currency.
/// * [share] - This member's shares, in minor units of the base currency.
@BuiltValue()
abstract class MemberSumResponse
    implements Built<MemberSumResponse, MemberSumResponseBuilder> {
  /// May be a removed member.
  @BuiltValueField(wireName: r'memberId')
  String get memberId;

  /// The expenses this member paid, in minor units of the base currency.
  @BuiltValueField(wireName: r'paid')
  int get paid;

  /// This member's shares, in minor units of the base currency.
  @BuiltValueField(wireName: r'share')
  int get share;

  MemberSumResponse._();

  factory MemberSumResponse([void updates(MemberSumResponseBuilder b)]) =
      _$MemberSumResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MemberSumResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MemberSumResponse> get serializer =>
      _$MemberSumResponseSerializer();
}

class _$MemberSumResponseSerializer
    implements PrimitiveSerializer<MemberSumResponse> {
  @override
  final Iterable<Type> types = const [MemberSumResponse, _$MemberSumResponse];

  @override
  final String wireName = r'MemberSumResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MemberSumResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'memberId';
    yield serializers.serialize(
      object.memberId,
      specifiedType: const FullType(String),
    );
    yield r'paid';
    yield serializers.serialize(
      object.paid,
      specifiedType: const FullType(int),
    );
    yield r'share';
    yield serializers.serialize(
      object.share,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    MemberSumResponse object, {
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
    required MemberSumResponseBuilder result,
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
        case r'paid':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.paid = valueDes;
          break;
        case r'share':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.share = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  MemberSumResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MemberSumResponseBuilder();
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
