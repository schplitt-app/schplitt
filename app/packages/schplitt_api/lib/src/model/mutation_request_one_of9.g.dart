// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mutation_request_one_of9.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const MutationRequestOneOf9TypeEnum
_$mutationRequestOneOf9TypeEnum_addPlaceholder =
    const MutationRequestOneOf9TypeEnum._('addPlaceholder');

MutationRequestOneOf9TypeEnum _$mutationRequestOneOf9TypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'addPlaceholder':
      return _$mutationRequestOneOf9TypeEnum_addPlaceholder;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<MutationRequestOneOf9TypeEnum>
_$mutationRequestOneOf9TypeEnumValues = BuiltSet<MutationRequestOneOf9TypeEnum>(
  const <MutationRequestOneOf9TypeEnum>[
    _$mutationRequestOneOf9TypeEnum_addPlaceholder,
  ],
);

Serializer<MutationRequestOneOf9TypeEnum>
_$mutationRequestOneOf9TypeEnumSerializer =
    _$MutationRequestOneOf9TypeEnumSerializer();

class _$MutationRequestOneOf9TypeEnumSerializer
    implements PrimitiveSerializer<MutationRequestOneOf9TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'addPlaceholder': 'addPlaceholder',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'addPlaceholder': 'addPlaceholder',
  };

  @override
  final Iterable<Type> types = const <Type>[MutationRequestOneOf9TypeEnum];
  @override
  final String wireName = 'MutationRequestOneOf9TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf9TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  MutationRequestOneOf9TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => MutationRequestOneOf9TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$MutationRequestOneOf9 extends MutationRequestOneOf9 {
  @override
  final MutationRequestOneOf9TypeEnum type;
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String memberId;
  @override
  final AddPlaceholderRequest member;

  factory _$MutationRequestOneOf9([
    void Function(MutationRequestOneOf9Builder)? updates,
  ]) => (MutationRequestOneOf9Builder()..update(updates))._build();

  _$MutationRequestOneOf9._({
    required this.type,
    required this.id,
    required this.groupId,
    required this.memberId,
    required this.member,
  }) : super._();
  @override
  MutationRequestOneOf9 rebuild(
    void Function(MutationRequestOneOf9Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  MutationRequestOneOf9Builder toBuilder() =>
      MutationRequestOneOf9Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MutationRequestOneOf9 &&
        type == other.type &&
        id == other.id &&
        groupId == other.groupId &&
        memberId == other.memberId &&
        member == other.member;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, memberId.hashCode);
    _$hash = $jc(_$hash, member.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'MutationRequestOneOf9')
          ..add('type', type)
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('memberId', memberId)
          ..add('member', member))
        .toString();
  }
}

class MutationRequestOneOf9Builder
    implements
        Builder<MutationRequestOneOf9, MutationRequestOneOf9Builder>,
        AddPlaceholderMutationBuilder {
  _$MutationRequestOneOf9? _$v;

  MutationRequestOneOf9TypeEnum? _type;
  MutationRequestOneOf9TypeEnum? get type => _$this._type;
  set type(covariant MutationRequestOneOf9TypeEnum? type) =>
      _$this._type = type;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

  String? _groupId;
  String? get groupId => _$this._groupId;
  set groupId(covariant String? groupId) => _$this._groupId = groupId;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(covariant String? memberId) => _$this._memberId = memberId;

  AddPlaceholderRequestBuilder? _member;
  AddPlaceholderRequestBuilder get member =>
      _$this._member ??= AddPlaceholderRequestBuilder();
  set member(covariant AddPlaceholderRequestBuilder? member) =>
      _$this._member = member;

  MutationRequestOneOf9Builder() {
    MutationRequestOneOf9._defaults(this);
  }

  MutationRequestOneOf9Builder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _id = $v.id;
      _groupId = $v.groupId;
      _memberId = $v.memberId;
      _member = $v.member.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant MutationRequestOneOf9 other) {
    _$v = other as _$MutationRequestOneOf9;
  }

  @override
  void update(void Function(MutationRequestOneOf9Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MutationRequestOneOf9 build() => _build();

  _$MutationRequestOneOf9 _build() {
    _$MutationRequestOneOf9 _$result;
    try {
      _$result =
          _$v ??
          _$MutationRequestOneOf9._(
            type: BuiltValueNullFieldError.checkNotNull(
              type,
              r'MutationRequestOneOf9',
              'type',
            ),
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'MutationRequestOneOf9',
              'id',
            ),
            groupId: BuiltValueNullFieldError.checkNotNull(
              groupId,
              r'MutationRequestOneOf9',
              'groupId',
            ),
            memberId: BuiltValueNullFieldError.checkNotNull(
              memberId,
              r'MutationRequestOneOf9',
              'memberId',
            ),
            member: member.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'member';
        member.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'MutationRequestOneOf9',
          _$failedField,
          e.toString(),
        );
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
