//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:schplitt_api/src/model/category_snapshot_response.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'snapshot_response_one_of2.g.dart';

/// SnapshotResponseOneOf2
///
/// Properties:
/// * [name] - For a built-in category its `key`, for clients that do not know that field.
/// * [key] - Set for built-in categories; show it in the user's language.
/// * [type]
@BuiltValue()
abstract class SnapshotResponseOneOf2
    implements
        CategorySnapshotResponse,
        Built<SnapshotResponseOneOf2, SnapshotResponseOneOf2Builder> {
  @BuiltValueField(wireName: r'type')
  SnapshotResponseOneOf2TypeEnum get type;
  // enum typeEnum {  category,  };

  SnapshotResponseOneOf2._();

  factory SnapshotResponseOneOf2([
    void updates(SnapshotResponseOneOf2Builder b),
  ]) = _$SnapshotResponseOneOf2;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SnapshotResponseOneOf2Builder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SnapshotResponseOneOf2> get serializer =>
      _$SnapshotResponseOneOf2Serializer();
}

class _$SnapshotResponseOneOf2Serializer
    implements PrimitiveSerializer<SnapshotResponseOneOf2> {
  @override
  final Iterable<Type> types = const [
    SnapshotResponseOneOf2,
    _$SnapshotResponseOneOf2,
  ];

  @override
  final String wireName = r'SnapshotResponseOneOf2';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SnapshotResponseOneOf2 object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'type';
    yield serializers.serialize(
      object.type,
      specifiedType: const FullType(SnapshotResponseOneOf2TypeEnum),
    );
    yield r'name';
    yield serializers.serialize(
      object.name,
      specifiedType: const FullType(String),
    );
    if (object.key != null) {
      yield r'key';
      yield serializers.serialize(
        object.key,
        specifiedType: const FullType(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    SnapshotResponseOneOf2 object, {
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
    required SnapshotResponseOneOf2Builder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'type':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SnapshotResponseOneOf2TypeEnum),
          ) as SnapshotResponseOneOf2TypeEnum;
          result.type = valueDes;
          break;
        case r'name':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.name = valueDes;
          break;
        case r'key':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.key = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SnapshotResponseOneOf2 deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SnapshotResponseOneOf2Builder();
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

class SnapshotResponseOneOf2TypeEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'category')
  static const SnapshotResponseOneOf2TypeEnum category =
      _$snapshotResponseOneOf2TypeEnum_category;

  static Serializer<SnapshotResponseOneOf2TypeEnum> get serializer =>
      _$snapshotResponseOneOf2TypeEnumSerializer;

  const SnapshotResponseOneOf2TypeEnum._(String name) : super(name);

  static BuiltSet<SnapshotResponseOneOf2TypeEnum> get values =>
      _$snapshotResponseOneOf2TypeEnumValues;
  static SnapshotResponseOneOf2TypeEnum valueOf(String name) =>
      _$snapshotResponseOneOf2TypeEnumValueOf(name);
}
