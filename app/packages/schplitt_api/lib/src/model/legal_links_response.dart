//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'legal_links_response.g.dart';

/// LegalLinksResponse
///
/// Properties:
/// * [privacyPolicyUrl] - The operator's privacy policy; `null` if they named none.
/// * [legalNoticeUrl] - The operator's legal notice (in Germany, the Impressum); `null` if they named none.
@BuiltValue()
abstract class LegalLinksResponse
    implements Built<LegalLinksResponse, LegalLinksResponseBuilder> {
  /// The operator's privacy policy; `null` if they named none.
  @BuiltValueField(wireName: r'privacyPolicyUrl')
  String? get privacyPolicyUrl;

  /// The operator's legal notice (in Germany, the Impressum); `null` if they named none.
  @BuiltValueField(wireName: r'legalNoticeUrl')
  String? get legalNoticeUrl;

  LegalLinksResponse._();

  factory LegalLinksResponse([void updates(LegalLinksResponseBuilder b)]) =
      _$LegalLinksResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(LegalLinksResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<LegalLinksResponse> get serializer =>
      _$LegalLinksResponseSerializer();
}

class _$LegalLinksResponseSerializer
    implements PrimitiveSerializer<LegalLinksResponse> {
  @override
  final Iterable<Type> types = const [LegalLinksResponse, _$LegalLinksResponse];

  @override
  final String wireName = r'LegalLinksResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    LegalLinksResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    if (object.privacyPolicyUrl != null) {
      yield r'privacyPolicyUrl';
      yield serializers.serialize(
        object.privacyPolicyUrl,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.legalNoticeUrl != null) {
      yield r'legalNoticeUrl';
      yield serializers.serialize(
        object.legalNoticeUrl,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    LegalLinksResponse object, {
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
    required LegalLinksResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'privacyPolicyUrl':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.privacyPolicyUrl = valueDes;
          break;
        case r'legalNoticeUrl':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.legalNoticeUrl = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  LegalLinksResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = LegalLinksResponseBuilder();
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
