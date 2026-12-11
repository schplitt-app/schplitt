//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/payment_details_request.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'update_me_request.g.dart';

/// Changes to the signed-in user's profile; fields left out stay as they are.
///
/// Properties:
/// * [displayName] - The name other members see.
/// * [defaultCurrency] - Suggested as the base currency of new groups.
/// * [paymentDetails] - Where the user wants to be paid back; replaces what was saved.
@BuiltValue()
abstract class UpdateMeRequest
    implements Built<UpdateMeRequest, UpdateMeRequestBuilder> {
  /// The name other members see.
  @BuiltValueField(wireName: r'displayName')
  String? get displayName;

  /// Suggested as the base currency of new groups.
  @BuiltValueField(wireName: r'defaultCurrency')
  String? get defaultCurrency;

  /// Where the user wants to be paid back; replaces what was saved.
  @BuiltValueField(wireName: r'paymentDetails')
  PaymentDetailsRequest? get paymentDetails;

  UpdateMeRequest._();

  factory UpdateMeRequest([void updates(UpdateMeRequestBuilder b)]) =
      _$UpdateMeRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(UpdateMeRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<UpdateMeRequest> get serializer =>
      _$UpdateMeRequestSerializer();
}

class _$UpdateMeRequestSerializer
    implements PrimitiveSerializer<UpdateMeRequest> {
  @override
  final Iterable<Type> types = const [UpdateMeRequest, _$UpdateMeRequest];

  @override
  final String wireName = r'UpdateMeRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    UpdateMeRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    if (object.displayName != null) {
      yield r'displayName';
      yield serializers.serialize(
        object.displayName,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.defaultCurrency != null) {
      yield r'defaultCurrency';
      yield serializers.serialize(
        object.defaultCurrency,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.paymentDetails != null) {
      yield r'paymentDetails';
      yield serializers.serialize(
        object.paymentDetails,
        specifiedType: const FullType.nullable(PaymentDetailsRequest),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    UpdateMeRequest object, {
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
    required UpdateMeRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'displayName':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.displayName = valueDes;
          break;
        case r'defaultCurrency':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.defaultCurrency = valueDes;
          break;
        case r'paymentDetails':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(PaymentDetailsRequest),
          ) as PaymentDetailsRequest?;
          if (valueDes == null) continue;
          result.paymentDetails.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  UpdateMeRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = UpdateMeRequestBuilder();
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
