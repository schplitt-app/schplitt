// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mutation_request_one_of5.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const MutationRequestOneOf5TypeEnum
_$mutationRequestOneOf5TypeEnum_deletePayment =
    const MutationRequestOneOf5TypeEnum._('deletePayment');

MutationRequestOneOf5TypeEnum _$mutationRequestOneOf5TypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'deletePayment':
      return _$mutationRequestOneOf5TypeEnum_deletePayment;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<MutationRequestOneOf5TypeEnum>
_$mutationRequestOneOf5TypeEnumValues = BuiltSet<MutationRequestOneOf5TypeEnum>(
  const <MutationRequestOneOf5TypeEnum>[
    _$mutationRequestOneOf5TypeEnum_deletePayment,
  ],
);

Serializer<MutationRequestOneOf5TypeEnum>
_$mutationRequestOneOf5TypeEnumSerializer =
    _$MutationRequestOneOf5TypeEnumSerializer();

class _$MutationRequestOneOf5TypeEnumSerializer
    implements PrimitiveSerializer<MutationRequestOneOf5TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'deletePayment': 'deletePayment',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'deletePayment': 'deletePayment',
  };

  @override
  final Iterable<Type> types = const <Type>[MutationRequestOneOf5TypeEnum];
  @override
  final String wireName = 'MutationRequestOneOf5TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf5TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  MutationRequestOneOf5TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => MutationRequestOneOf5TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$MutationRequestOneOf5 extends MutationRequestOneOf5 {
  @override
  final MutationRequestOneOf5TypeEnum type;
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String paymentId;
  @override
  final int version;

  factory _$MutationRequestOneOf5([
    void Function(MutationRequestOneOf5Builder)? updates,
  ]) => (MutationRequestOneOf5Builder()..update(updates))._build();

  _$MutationRequestOneOf5._({
    required this.type,
    required this.id,
    required this.groupId,
    required this.paymentId,
    required this.version,
  }) : super._();
  @override
  MutationRequestOneOf5 rebuild(
    void Function(MutationRequestOneOf5Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  MutationRequestOneOf5Builder toBuilder() =>
      MutationRequestOneOf5Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MutationRequestOneOf5 &&
        type == other.type &&
        id == other.id &&
        groupId == other.groupId &&
        paymentId == other.paymentId &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, paymentId.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'MutationRequestOneOf5')
          ..add('type', type)
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('paymentId', paymentId)
          ..add('version', version))
        .toString();
  }
}

class MutationRequestOneOf5Builder
    implements
        Builder<MutationRequestOneOf5, MutationRequestOneOf5Builder>,
        DeletePaymentMutationBuilder {
  _$MutationRequestOneOf5? _$v;

  MutationRequestOneOf5TypeEnum? _type;
  MutationRequestOneOf5TypeEnum? get type => _$this._type;
  set type(covariant MutationRequestOneOf5TypeEnum? type) =>
      _$this._type = type;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

  String? _groupId;
  String? get groupId => _$this._groupId;
  set groupId(covariant String? groupId) => _$this._groupId = groupId;

  String? _paymentId;
  String? get paymentId => _$this._paymentId;
  set paymentId(covariant String? paymentId) => _$this._paymentId = paymentId;

  int? _version;
  int? get version => _$this._version;
  set version(covariant int? version) => _$this._version = version;

  MutationRequestOneOf5Builder() {
    MutationRequestOneOf5._defaults(this);
  }

  MutationRequestOneOf5Builder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _id = $v.id;
      _groupId = $v.groupId;
      _paymentId = $v.paymentId;
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant MutationRequestOneOf5 other) {
    _$v = other as _$MutationRequestOneOf5;
  }

  @override
  void update(void Function(MutationRequestOneOf5Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MutationRequestOneOf5 build() => _build();

  _$MutationRequestOneOf5 _build() {
    final _$result =
        _$v ??
        _$MutationRequestOneOf5._(
          type: BuiltValueNullFieldError.checkNotNull(
            type,
            r'MutationRequestOneOf5',
            'type',
          ),
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'MutationRequestOneOf5',
            'id',
          ),
          groupId: BuiltValueNullFieldError.checkNotNull(
            groupId,
            r'MutationRequestOneOf5',
            'groupId',
          ),
          paymentId: BuiltValueNullFieldError.checkNotNull(
            paymentId,
            r'MutationRequestOneOf5',
            'paymentId',
          ),
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'MutationRequestOneOf5',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
