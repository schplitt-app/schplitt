//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:schplitt_api/src/model/member_role.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'group_summary_response.g.dart';

/// A group in the list of the user's groups.
///
/// Properties:
/// * [id]
/// * [name]
/// * [baseCurrency] - ISO 4217 code; balances are in this currency.
/// * [role] - The user's role in the group.
/// * [version]
@BuiltValue()
abstract class GroupSummaryResponse
    implements Built<GroupSummaryResponse, GroupSummaryResponseBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'name')
  String get name;

  /// ISO 4217 code; balances are in this currency.
  @BuiltValueField(wireName: r'baseCurrency')
  String get baseCurrency;

  /// The user's role in the group.
  @BuiltValueField(wireName: r'role')
  MemberRole get role;
  // enum roleEnum {  owner,  member,  };

  @BuiltValueField(wireName: r'version')
  int get version;

  GroupSummaryResponse._();

  factory GroupSummaryResponse([void updates(GroupSummaryResponseBuilder b)]) =
      _$GroupSummaryResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(GroupSummaryResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<GroupSummaryResponse> get serializer =>
      _$GroupSummaryResponseSerializer();
}

class _$GroupSummaryResponseSerializer
    implements PrimitiveSerializer<GroupSummaryResponse> {
  @override
  final Iterable<Type> types = const [
    GroupSummaryResponse,
    _$GroupSummaryResponse,
  ];

  @override
  final String wireName = r'GroupSummaryResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    GroupSummaryResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'name';
    yield serializers.serialize(
      object.name,
      specifiedType: const FullType(String),
    );
    yield r'baseCurrency';
    yield serializers.serialize(
      object.baseCurrency,
      specifiedType: const FullType(String),
    );
    yield r'role';
    yield serializers.serialize(
      object.role,
      specifiedType: const FullType(MemberRole),
    );
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    GroupSummaryResponse object, {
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
    required GroupSummaryResponseBuilder result,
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
        case r'name':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.name = valueDes;
          break;
        case r'baseCurrency':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.baseCurrency = valueDes;
          break;
        case r'role':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(MemberRole),
          ) as MemberRole;
          result.role = valueDes;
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
  GroupSummaryResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = GroupSummaryResponseBuilder();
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
