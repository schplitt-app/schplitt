// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'entry_response_one_of1.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const EntryResponseOneOf1TypeEnum _$entryResponseOneOf1TypeEnum_payment =
    const EntryResponseOneOf1TypeEnum._('payment');

EntryResponseOneOf1TypeEnum _$entryResponseOneOf1TypeEnumValueOf(String name) {
  switch (name) {
    case 'payment':
      return _$entryResponseOneOf1TypeEnum_payment;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<EntryResponseOneOf1TypeEnum>
_$entryResponseOneOf1TypeEnumValues = BuiltSet<EntryResponseOneOf1TypeEnum>(
  const <EntryResponseOneOf1TypeEnum>[_$entryResponseOneOf1TypeEnum_payment],
);

Serializer<EntryResponseOneOf1TypeEnum>
_$entryResponseOneOf1TypeEnumSerializer =
    _$EntryResponseOneOf1TypeEnumSerializer();

class _$EntryResponseOneOf1TypeEnumSerializer
    implements PrimitiveSerializer<EntryResponseOneOf1TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'payment': 'payment',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'payment': 'payment',
  };

  @override
  final Iterable<Type> types = const <Type>[EntryResponseOneOf1TypeEnum];
  @override
  final String wireName = 'EntryResponseOneOf1TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    EntryResponseOneOf1TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  EntryResponseOneOf1TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => EntryResponseOneOf1TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$EntryResponseOneOf1 extends EntryResponseOneOf1 {
  @override
  final EntryResponseOneOf1TypeEnum type;
  @override
  final String id;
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
  final ExchangeRateSource? rateSource;
  @override
  final int baseAmount;
  @override
  final Date paidOn;
  @override
  final String? note;
  @override
  final String? createdBy;
  @override
  final int version;

  factory _$EntryResponseOneOf1([
    void Function(EntryResponseOneOf1Builder)? updates,
  ]) => (EntryResponseOneOf1Builder()..update(updates))._build();

  _$EntryResponseOneOf1._({
    required this.type,
    required this.id,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
    required this.currency,
    this.exchangeRate,
    this.rateSource,
    required this.baseAmount,
    required this.paidOn,
    this.note,
    this.createdBy,
    required this.version,
  }) : super._();
  @override
  EntryResponseOneOf1 rebuild(
    void Function(EntryResponseOneOf1Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  EntryResponseOneOf1Builder toBuilder() =>
      EntryResponseOneOf1Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is EntryResponseOneOf1 &&
        type == other.type &&
        id == other.id &&
        fromMemberId == other.fromMemberId &&
        toMemberId == other.toMemberId &&
        amount == other.amount &&
        currency == other.currency &&
        exchangeRate == other.exchangeRate &&
        rateSource == other.rateSource &&
        baseAmount == other.baseAmount &&
        paidOn == other.paidOn &&
        note == other.note &&
        createdBy == other.createdBy &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, fromMemberId.hashCode);
    _$hash = $jc(_$hash, toMemberId.hashCode);
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jc(_$hash, currency.hashCode);
    _$hash = $jc(_$hash, exchangeRate.hashCode);
    _$hash = $jc(_$hash, rateSource.hashCode);
    _$hash = $jc(_$hash, baseAmount.hashCode);
    _$hash = $jc(_$hash, paidOn.hashCode);
    _$hash = $jc(_$hash, note.hashCode);
    _$hash = $jc(_$hash, createdBy.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'EntryResponseOneOf1')
          ..add('type', type)
          ..add('id', id)
          ..add('fromMemberId', fromMemberId)
          ..add('toMemberId', toMemberId)
          ..add('amount', amount)
          ..add('currency', currency)
          ..add('exchangeRate', exchangeRate)
          ..add('rateSource', rateSource)
          ..add('baseAmount', baseAmount)
          ..add('paidOn', paidOn)
          ..add('note', note)
          ..add('createdBy', createdBy)
          ..add('version', version))
        .toString();
  }
}

class EntryResponseOneOf1Builder
    implements
        Builder<EntryResponseOneOf1, EntryResponseOneOf1Builder>,
        PaymentResponseBuilder {
  _$EntryResponseOneOf1? _$v;

  EntryResponseOneOf1TypeEnum? _type;
  EntryResponseOneOf1TypeEnum? get type => _$this._type;
  set type(covariant EntryResponseOneOf1TypeEnum? type) => _$this._type = type;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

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

  ExchangeRateSource? _rateSource;
  ExchangeRateSource? get rateSource => _$this._rateSource;
  set rateSource(covariant ExchangeRateSource? rateSource) =>
      _$this._rateSource = rateSource;

  int? _baseAmount;
  int? get baseAmount => _$this._baseAmount;
  set baseAmount(covariant int? baseAmount) => _$this._baseAmount = baseAmount;

  Date? _paidOn;
  Date? get paidOn => _$this._paidOn;
  set paidOn(covariant Date? paidOn) => _$this._paidOn = paidOn;

  String? _note;
  String? get note => _$this._note;
  set note(covariant String? note) => _$this._note = note;

  String? _createdBy;
  String? get createdBy => _$this._createdBy;
  set createdBy(covariant String? createdBy) => _$this._createdBy = createdBy;

  int? _version;
  int? get version => _$this._version;
  set version(covariant int? version) => _$this._version = version;

  EntryResponseOneOf1Builder() {
    EntryResponseOneOf1._defaults(this);
  }

  EntryResponseOneOf1Builder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _id = $v.id;
      _fromMemberId = $v.fromMemberId;
      _toMemberId = $v.toMemberId;
      _amount = $v.amount;
      _currency = $v.currency;
      _exchangeRate = $v.exchangeRate;
      _rateSource = $v.rateSource;
      _baseAmount = $v.baseAmount;
      _paidOn = $v.paidOn;
      _note = $v.note;
      _createdBy = $v.createdBy;
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant EntryResponseOneOf1 other) {
    _$v = other as _$EntryResponseOneOf1;
  }

  @override
  void update(void Function(EntryResponseOneOf1Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  EntryResponseOneOf1 build() => _build();

  _$EntryResponseOneOf1 _build() {
    final _$result =
        _$v ??
        _$EntryResponseOneOf1._(
          type: BuiltValueNullFieldError.checkNotNull(
            type,
            r'EntryResponseOneOf1',
            'type',
          ),
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'EntryResponseOneOf1',
            'id',
          ),
          fromMemberId: BuiltValueNullFieldError.checkNotNull(
            fromMemberId,
            r'EntryResponseOneOf1',
            'fromMemberId',
          ),
          toMemberId: BuiltValueNullFieldError.checkNotNull(
            toMemberId,
            r'EntryResponseOneOf1',
            'toMemberId',
          ),
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'EntryResponseOneOf1',
            'amount',
          ),
          currency: BuiltValueNullFieldError.checkNotNull(
            currency,
            r'EntryResponseOneOf1',
            'currency',
          ),
          exchangeRate: exchangeRate,
          rateSource: rateSource,
          baseAmount: BuiltValueNullFieldError.checkNotNull(
            baseAmount,
            r'EntryResponseOneOf1',
            'baseAmount',
          ),
          paidOn: BuiltValueNullFieldError.checkNotNull(
            paidOn,
            r'EntryResponseOneOf1',
            'paidOn',
          ),
          note: note,
          createdBy: createdBy,
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'EntryResponseOneOf1',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
