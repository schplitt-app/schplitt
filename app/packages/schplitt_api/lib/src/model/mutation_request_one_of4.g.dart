// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mutation_request_one_of4.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const MutationRequestOneOf4TypeEnum
_$mutationRequestOneOf4TypeEnum_updatePayment =
    const MutationRequestOneOf4TypeEnum._('updatePayment');

MutationRequestOneOf4TypeEnum _$mutationRequestOneOf4TypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'updatePayment':
      return _$mutationRequestOneOf4TypeEnum_updatePayment;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<MutationRequestOneOf4TypeEnum>
_$mutationRequestOneOf4TypeEnumValues = BuiltSet<MutationRequestOneOf4TypeEnum>(
  const <MutationRequestOneOf4TypeEnum>[
    _$mutationRequestOneOf4TypeEnum_updatePayment,
  ],
);

Serializer<MutationRequestOneOf4TypeEnum>
_$mutationRequestOneOf4TypeEnumSerializer =
    _$MutationRequestOneOf4TypeEnumSerializer();

class _$MutationRequestOneOf4TypeEnumSerializer
    implements PrimitiveSerializer<MutationRequestOneOf4TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'updatePayment': 'updatePayment',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'updatePayment': 'updatePayment',
  };

  @override
  final Iterable<Type> types = const <Type>[MutationRequestOneOf4TypeEnum];
  @override
  final String wireName = 'MutationRequestOneOf4TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestOneOf4TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  MutationRequestOneOf4TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => MutationRequestOneOf4TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$MutationRequestOneOf4 extends MutationRequestOneOf4 {
  @override
  final MutationRequestOneOf4TypeEnum type;
  @override
  final String id;
  @override
  final String groupId;
  @override
  final String paymentId;
  @override
  final UpdatePaymentRequest payment;

  factory _$MutationRequestOneOf4([
    void Function(MutationRequestOneOf4Builder)? updates,
  ]) => (MutationRequestOneOf4Builder()..update(updates))._build();

  _$MutationRequestOneOf4._({
    required this.type,
    required this.id,
    required this.groupId,
    required this.paymentId,
    required this.payment,
  }) : super._();
  @override
  MutationRequestOneOf4 rebuild(
    void Function(MutationRequestOneOf4Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  MutationRequestOneOf4Builder toBuilder() =>
      MutationRequestOneOf4Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MutationRequestOneOf4 &&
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
    return (newBuiltValueToStringHelper(r'MutationRequestOneOf4')
          ..add('type', type)
          ..add('id', id)
          ..add('groupId', groupId)
          ..add('paymentId', paymentId)
          ..add('payment', payment))
        .toString();
  }
}

class MutationRequestOneOf4Builder
    implements
        Builder<MutationRequestOneOf4, MutationRequestOneOf4Builder>,
        UpdatePaymentMutationBuilder {
  _$MutationRequestOneOf4? _$v;

  MutationRequestOneOf4TypeEnum? _type;
  MutationRequestOneOf4TypeEnum? get type => _$this._type;
  set type(covariant MutationRequestOneOf4TypeEnum? type) =>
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

  UpdatePaymentRequestBuilder? _payment;
  UpdatePaymentRequestBuilder get payment =>
      _$this._payment ??= UpdatePaymentRequestBuilder();
  set payment(covariant UpdatePaymentRequestBuilder? payment) =>
      _$this._payment = payment;

  MutationRequestOneOf4Builder() {
    MutationRequestOneOf4._defaults(this);
  }

  MutationRequestOneOf4Builder get _$this {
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
  void replace(covariant MutationRequestOneOf4 other) {
    _$v = other as _$MutationRequestOneOf4;
  }

  @override
  void update(void Function(MutationRequestOneOf4Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MutationRequestOneOf4 build() => _build();

  _$MutationRequestOneOf4 _build() {
    _$MutationRequestOneOf4 _$result;
    try {
      _$result =
          _$v ??
          _$MutationRequestOneOf4._(
            type: BuiltValueNullFieldError.checkNotNull(
              type,
              r'MutationRequestOneOf4',
              'type',
            ),
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'MutationRequestOneOf4',
              'id',
            ),
            groupId: BuiltValueNullFieldError.checkNotNull(
              groupId,
              r'MutationRequestOneOf4',
              'groupId',
            ),
            paymentId: BuiltValueNullFieldError.checkNotNull(
              paymentId,
              r'MutationRequestOneOf4',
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
          r'MutationRequestOneOf4',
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
