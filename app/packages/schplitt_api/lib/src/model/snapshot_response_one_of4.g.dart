// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'snapshot_response_one_of4.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const SnapshotResponseOneOf4TypeEnum _$snapshotResponseOneOf4TypeEnum_payment =
    const SnapshotResponseOneOf4TypeEnum._('payment');

SnapshotResponseOneOf4TypeEnum _$snapshotResponseOneOf4TypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'payment':
      return _$snapshotResponseOneOf4TypeEnum_payment;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<SnapshotResponseOneOf4TypeEnum>
_$snapshotResponseOneOf4TypeEnumValues =
    BuiltSet<SnapshotResponseOneOf4TypeEnum>(
      const <SnapshotResponseOneOf4TypeEnum>[
        _$snapshotResponseOneOf4TypeEnum_payment,
      ],
    );

Serializer<SnapshotResponseOneOf4TypeEnum>
_$snapshotResponseOneOf4TypeEnumSerializer =
    _$SnapshotResponseOneOf4TypeEnumSerializer();

class _$SnapshotResponseOneOf4TypeEnumSerializer
    implements PrimitiveSerializer<SnapshotResponseOneOf4TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'payment': 'payment',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'payment': 'payment',
  };

  @override
  final Iterable<Type> types = const <Type>[SnapshotResponseOneOf4TypeEnum];
  @override
  final String wireName = 'SnapshotResponseOneOf4TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    SnapshotResponseOneOf4TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  SnapshotResponseOneOf4TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => SnapshotResponseOneOf4TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$SnapshotResponseOneOf4 extends SnapshotResponseOneOf4 {
  @override
  final SnapshotResponseOneOf4TypeEnum type;
  @override
  final String fromMemberId;
  @override
  final String toMemberId;
  @override
  final int amount;
  @override
  final String currency;
  @override
  final String? exchangeRate;
  @override
  final int baseAmount;
  @override
  final Date paidOn;
  @override
  final String? note;

  factory _$SnapshotResponseOneOf4([
    void Function(SnapshotResponseOneOf4Builder)? updates,
  ]) => (SnapshotResponseOneOf4Builder()..update(updates))._build();

  _$SnapshotResponseOneOf4._({
    required this.type,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
    required this.currency,
    this.exchangeRate,
    required this.baseAmount,
    required this.paidOn,
    this.note,
  }) : super._();
  @override
  SnapshotResponseOneOf4 rebuild(
    void Function(SnapshotResponseOneOf4Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  SnapshotResponseOneOf4Builder toBuilder() =>
      SnapshotResponseOneOf4Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SnapshotResponseOneOf4 &&
        type == other.type &&
        fromMemberId == other.fromMemberId &&
        toMemberId == other.toMemberId &&
        amount == other.amount &&
        currency == other.currency &&
        exchangeRate == other.exchangeRate &&
        baseAmount == other.baseAmount &&
        paidOn == other.paidOn &&
        note == other.note;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, fromMemberId.hashCode);
    _$hash = $jc(_$hash, toMemberId.hashCode);
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jc(_$hash, currency.hashCode);
    _$hash = $jc(_$hash, exchangeRate.hashCode);
    _$hash = $jc(_$hash, baseAmount.hashCode);
    _$hash = $jc(_$hash, paidOn.hashCode);
    _$hash = $jc(_$hash, note.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SnapshotResponseOneOf4')
          ..add('type', type)
          ..add('fromMemberId', fromMemberId)
          ..add('toMemberId', toMemberId)
          ..add('amount', amount)
          ..add('currency', currency)
          ..add('exchangeRate', exchangeRate)
          ..add('baseAmount', baseAmount)
          ..add('paidOn', paidOn)
          ..add('note', note))
        .toString();
  }
}

class SnapshotResponseOneOf4Builder
    implements
        Builder<SnapshotResponseOneOf4, SnapshotResponseOneOf4Builder>,
        PaymentSnapshotResponseBuilder {
  _$SnapshotResponseOneOf4? _$v;

  SnapshotResponseOneOf4TypeEnum? _type;
  SnapshotResponseOneOf4TypeEnum? get type => _$this._type;
  set type(covariant SnapshotResponseOneOf4TypeEnum? type) =>
      _$this._type = type;

  String? _fromMemberId;
  String? get fromMemberId => _$this._fromMemberId;
  set fromMemberId(covariant String? fromMemberId) =>
      _$this._fromMemberId = fromMemberId;

  String? _toMemberId;
  String? get toMemberId => _$this._toMemberId;
  set toMemberId(covariant String? toMemberId) =>
      _$this._toMemberId = toMemberId;

  int? _amount;
  int? get amount => _$this._amount;
  set amount(covariant int? amount) => _$this._amount = amount;

  String? _currency;
  String? get currency => _$this._currency;
  set currency(covariant String? currency) => _$this._currency = currency;

  String? _exchangeRate;
  String? get exchangeRate => _$this._exchangeRate;
  set exchangeRate(covariant String? exchangeRate) =>
      _$this._exchangeRate = exchangeRate;

  int? _baseAmount;
  int? get baseAmount => _$this._baseAmount;
  set baseAmount(covariant int? baseAmount) => _$this._baseAmount = baseAmount;

  Date? _paidOn;
  Date? get paidOn => _$this._paidOn;
  set paidOn(covariant Date? paidOn) => _$this._paidOn = paidOn;

  String? _note;
  String? get note => _$this._note;
  set note(covariant String? note) => _$this._note = note;

  SnapshotResponseOneOf4Builder() {
    SnapshotResponseOneOf4._defaults(this);
  }

  SnapshotResponseOneOf4Builder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _fromMemberId = $v.fromMemberId;
      _toMemberId = $v.toMemberId;
      _amount = $v.amount;
      _currency = $v.currency;
      _exchangeRate = $v.exchangeRate;
      _baseAmount = $v.baseAmount;
      _paidOn = $v.paidOn;
      _note = $v.note;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant SnapshotResponseOneOf4 other) {
    _$v = other as _$SnapshotResponseOneOf4;
  }

  @override
  void update(void Function(SnapshotResponseOneOf4Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SnapshotResponseOneOf4 build() => _build();

  _$SnapshotResponseOneOf4 _build() {
    final _$result =
        _$v ??
        _$SnapshotResponseOneOf4._(
          type: BuiltValueNullFieldError.checkNotNull(
            type,
            r'SnapshotResponseOneOf4',
            'type',
          ),
          fromMemberId: BuiltValueNullFieldError.checkNotNull(
            fromMemberId,
            r'SnapshotResponseOneOf4',
            'fromMemberId',
          ),
          toMemberId: BuiltValueNullFieldError.checkNotNull(
            toMemberId,
            r'SnapshotResponseOneOf4',
            'toMemberId',
          ),
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'SnapshotResponseOneOf4',
            'amount',
          ),
          currency: BuiltValueNullFieldError.checkNotNull(
            currency,
            r'SnapshotResponseOneOf4',
            'currency',
          ),
          exchangeRate: exchangeRate,
          baseAmount: BuiltValueNullFieldError.checkNotNull(
            baseAmount,
            r'SnapshotResponseOneOf4',
            'baseAmount',
          ),
          paidOn: BuiltValueNullFieldError.checkNotNull(
            paidOn,
            r'SnapshotResponseOneOf4',
            'paidOn',
          ),
          note: note,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
