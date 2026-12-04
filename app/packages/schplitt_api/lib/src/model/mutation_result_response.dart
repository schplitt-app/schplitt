//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/mutation_outcome.dart';
import 'package:schplitt_api/src/model/problem.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'mutation_result_response.g.dart';

/// MutationResultResponse
///
/// Properties:
/// * [id] - The mutation's `id`.
/// * [outcome]
/// * [problem] - For `failed`: what the operation would answer online, with the same `status` and `code`.
@BuiltValue()
abstract class MutationResultResponse
    implements Built<MutationResultResponse, MutationResultResponseBuilder> {
  /// The mutation's `id`.
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'outcome')
  MutationOutcome get outcome;
  // enum outcomeEnum {  applied,  failed,  };

  /// For `failed`: what the operation would answer online, with the same `status` and `code`.
  @BuiltValueField(wireName: r'problem')
  Problem? get problem;

  MutationResultResponse._();

  factory MutationResultResponse([
    void updates(MutationResultResponseBuilder b),
  ]) = _$MutationResultResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(MutationResultResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<MutationResultResponse> get serializer =>
      _$MutationResultResponseSerializer();
}

class _$MutationResultResponseSerializer
    implements PrimitiveSerializer<MutationResultResponse> {
  @override
  final Iterable<Type> types = const [
    MutationResultResponse,
    _$MutationResultResponse,
  ];

  @override
  final String wireName = r'MutationResultResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    MutationResultResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'outcome';
    yield serializers.serialize(
      object.outcome,
      specifiedType: const FullType(MutationOutcome),
    );
    if (object.problem != null) {
      yield r'problem';
      yield serializers.serialize(
        object.problem,
        specifiedType: const FullType(Problem),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    MutationResultResponse object, {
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
    required MutationResultResponseBuilder result,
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
        case r'outcome':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(MutationOutcome),
          ) as MutationOutcome;
          result.outcome = valueDes;
          break;
        case r'problem':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(Problem),
          ) as Problem?;
          if (valueDes == null) continue;
          result.problem.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  MutationResultResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = MutationResultResponseBuilder();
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
