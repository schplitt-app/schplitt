//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'receipt_response.g.dart';

/// ReceiptResponse
///
/// Properties:
/// * [id]
/// * [expenseId]
/// * [mediaType] - What the file is, by its content: `image/jpeg`, `image/png`, `image/heic` or `application/pdf`.
/// * [size] - In bytes.
/// * [sha256] - SHA-256 of the file, lowercase hex.
/// * [createdBy] - The member who uploaded it, also after they left; `null` once their account is deleted.
/// * [version] - Send it back when deleting the receipt.
@BuiltValue()
abstract class ReceiptResponse
    implements Built<ReceiptResponse, ReceiptResponseBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'expenseId')
  String get expenseId;

  /// What the file is, by its content: `image/jpeg`, `image/png`, `image/heic` or `application/pdf`.
  @BuiltValueField(wireName: r'mediaType')
  String get mediaType;

  /// In bytes.
  @BuiltValueField(wireName: r'size')
  int get size;

  /// SHA-256 of the file, lowercase hex.
  @BuiltValueField(wireName: r'sha256')
  String get sha256;

  /// The member who uploaded it, also after they left; `null` once their account is deleted.
  @BuiltValueField(wireName: r'createdBy')
  String? get createdBy;

  /// Send it back when deleting the receipt.
  @BuiltValueField(wireName: r'version')
  int get version;

  ReceiptResponse._();

  factory ReceiptResponse([void updates(ReceiptResponseBuilder b)]) =
      _$ReceiptResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ReceiptResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ReceiptResponse> get serializer =>
      _$ReceiptResponseSerializer();
}

class _$ReceiptResponseSerializer
    implements PrimitiveSerializer<ReceiptResponse> {
  @override
  final Iterable<Type> types = const [ReceiptResponse, _$ReceiptResponse];

  @override
  final String wireName = r'ReceiptResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ReceiptResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'expenseId';
    yield serializers.serialize(
      object.expenseId,
      specifiedType: const FullType(String),
    );
    yield r'mediaType';
    yield serializers.serialize(
      object.mediaType,
      specifiedType: const FullType(String),
    );
    yield r'size';
    yield serializers.serialize(
      object.size,
      specifiedType: const FullType(int),
    );
    yield r'sha256';
    yield serializers.serialize(
      object.sha256,
      specifiedType: const FullType(String),
    );
    if (object.createdBy != null) {
      yield r'createdBy';
      yield serializers.serialize(
        object.createdBy,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    ReceiptResponse object, {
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
    required ReceiptResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.id = valueDes;
          break;
        case r'expenseId':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.expenseId = valueDes;
          break;
        case r'mediaType':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.mediaType = valueDes;
          break;
        case r'size':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.size = valueDes;
          break;
        case r'sha256':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.sha256 = valueDes;
          break;
        case r'createdBy':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.createdBy = valueDes;
          break;
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ReceiptResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ReceiptResponseBuilder();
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
