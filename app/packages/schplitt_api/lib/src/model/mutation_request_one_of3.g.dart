// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mutation_request_one_of3.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const MutationRequestOneOf3TypeEnum
_$mutationRequestOneOf3TypeEnum_createPayment =
    const MutationRequestOneOf3TypeEnum._('createPayment');

MutationRequestOneOf3TypeEnum _$mutationRequestOneOf3TypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'createPayment':
      return _$mutationRequestOneOf3TypeEnum_createPayment;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<MutationRequestOneOf3TypeEnum>
_$mutationRequestOneOf3TypeEnumValues = BuiltSet<MutationRequestOneOf3TypeEnum>(
  const <MutationRequestOneOf3TypeEnum>[
    _$mutationRequestOneOf3TypeEnum_createPayment,
  ],
);

Serializer<MutationRequestOneOf3TypeEnum>
_$mutationRequestOneOf3TypeEnumSerializer =
    _$MutationRequestOneOf3TypeEnumSerializer();

class _$MutationRequestOneOf3TypeEnumSerializer
    implements PrimitiveSerializer<MutationRequestOneOf3TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'createPayment': 'createPayment',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'createPayment': 'createPayment',
  };

  @override
  final Iterable<Type> types = const <Type>[MutationRequestOneOf3TypeEnum];
  @override
  final String wireName = 'MutationRequestOneOf3TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf3TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  MutationRequestOneOf3TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => MutationRequestOneOf3TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$MutationRequestOneOf3 extends MutationRequestOneOf3 {
  @override
  final MutationRequestOneOf3TypeEnum type;
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String paymentId;
  @override
  final CreatePaymentRequest payment;

  factory _$MutationRequestOneOf3([
    void Function(MutationRequestOneOf3Builder)? updates,
  ]) => (MutationRequestOneOf3Builder()..update(updates))._build();

  _$MutationRequestOneOf3._({
    required this.type,
    required this.id,
    required this.groupId,
    required this.paymentId,
    required this.payment,
  }) : super._();
  @override
  MutationRequestOneOf3 rebuild(
    void Function(MutationRequestOneOf3Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  MutationRequestOneOf3Builder toBuilder() =>
      MutationRequestOneOf3Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MutationRequestOneOf3 &&
        type == other.type &&
        id == other.id &&
        groupId == other.groupId &&
        paymentId == other.paymentId &&
        payment == other.payment;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, groupId.hashCode);
    _$hash = $jc(_$hash, paymentId.hashCode);
    _$hash = $jc(_$hash, payment.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'MutationRequestOneOf3')
          ..add('type', type)
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('paymentId', paymentId)
          ..add('payment', payment))
        .toString();
  }
}

class MutationRequestOneOf3Builder
    implements
        Builder<MutationRequestOneOf3, MutationRequestOneOf3Builder>,
        CreatePaymentMutationBuilder {
  _$MutationRequestOneOf3? _$v;

  MutationRequestOneOf3TypeEnum? _type;
  MutationRequestOneOf3TypeEnum? get type => _$this._type;
  set type(covariant MutationRequestOneOf3TypeEnum? type) =>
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

  CreatePaymentRequestBuilder? _payment;
  CreatePaymentRequestBuilder get payment =>
      _$this._payment ??= CreatePaymentRequestBuilder();
  set payment(covariant CreatePaymentRequestBuilder? payment) =>
      _$this._payment = payment;

  MutationRequestOneOf3Builder() {
    MutationRequestOneOf3._defaults(this);
  }

  MutationRequestOneOf3Builder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _id = $v.id;
      _groupId = $v.groupId;
      _paymentId = $v.paymentId;
      _payment = $v.payment.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant MutationRequestOneOf3 other) {
    _$v = other as _$MutationRequestOneOf3;
  }

  @override
  void update(void Function(MutationRequestOneOf3Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MutationRequestOneOf3 build() => _build();

  _$MutationRequestOneOf3 _build() {
    _$MutationRequestOneOf3 _$result;
    try {
      _$result =
          _$v ??
          _$MutationRequestOneOf3._(
            type: BuiltValueNullFieldError.checkNotNull(
              type,
              r'MutationRequestOneOf3',
              'type',
            ),
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'MutationRequestOneOf3',
              'id',
            ),
            groupId: BuiltValueNullFieldError.checkNotNull(
              groupId,
              r'MutationRequestOneOf3',
              'groupId',
            ),
            paymentId: BuiltValueNullFieldError.checkNotNull(
              paymentId,
              r'MutationRequestOneOf3',
              'paymentId',
            ),
            payment: payment.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'payment';
        payment.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'MutationRequestOneOf3',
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
