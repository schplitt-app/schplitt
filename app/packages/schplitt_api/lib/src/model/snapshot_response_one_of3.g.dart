// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'snapshot_response_one_of3.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const SnapshotResponseOneOf3TypeEnum _$snapshotResponseOneOf3TypeEnum_expense =
    const SnapshotResponseOneOf3TypeEnum._('expense');

SnapshotResponseOneOf3TypeEnum _$snapshotResponseOneOf3TypeEnumValueOf(
  String name,
) {
  switch (name) {
    case 'expense':
      return _$snapshotResponseOneOf3TypeEnum_expense;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<SnapshotResponseOneOf3TypeEnum>
_$snapshotResponseOneOf3TypeEnumValues =
    BuiltSet<SnapshotResponseOneOf3TypeEnum>(
      const <SnapshotResponseOneOf3TypeEnum>[
        _$snapshotResponseOneOf3TypeEnum_expense,
      ],
    );

Serializer<SnapshotResponseOneOf3TypeEnum>
_$snapshotResponseOneOf3TypeEnumSerializer =
    _$SnapshotResponseOneOf3TypeEnumSerializer();

class _$SnapshotResponseOneOf3TypeEnumSerializer
    implements PrimitiveSerializer<SnapshotResponseOneOf3TypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'expense': 'expense',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'expense': 'expense',
  };

  @override
  final Iterable<Type> types = const <Type>[SnapshotResponseOneOf3TypeEnum];
  @override
  final String wireName = 'SnapshotResponseOneOf3TypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    SnapshotResponseOneOf3TypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  SnapshotResponseOneOf3TypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => SnapshotResponseOneOf3TypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$SnapshotResponseOneOf3 extends SnapshotResponseOneOf3 {
  @override
  final SnapshotResponseOneOf3TypeEnum type;
  @override
  final String title;
  @override
  final String? categoryId;
  @override
  final Date spentOn;
  @override
  final int amount;
  @override
  final String currency;
  @override
  final String? exchangeRate;
  @override
  final int baseAmount;
  @override
  final SplitMethod splitMethod;
  @override
  final String? note;
  @override
  final BuiltList<SnapshotPayerResponse> payers;
  @override
  final BuiltList<SnapshotShareResponse> shares;

  factory _$SnapshotResponseOneOf3([
    void Function(SnapshotResponseOneOf3Builder)? updates,
  ]) => (SnapshotResponseOneOf3Builder()..update(updates))._build();

  _$SnapshotResponseOneOf3._({
    required this.type,
    required this.title,
    this.categoryId,
    required this.spentOn,
    required this.amount,
    required this.currency,
    this.exchangeRate,
    required this.baseAmount,
    required this.splitMethod,
    this.note,
    required this.payers,
    required this.shares,
  }) : super._();
  @override
  SnapshotResponseOneOf3 rebuild(
    void Function(SnapshotResponseOneOf3Builder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  SnapshotResponseOneOf3Builder toBuilder() =>
      SnapshotResponseOneOf3Builder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SnapshotResponseOneOf3 &&
        type == other.type &&
        title == other.title &&
        categoryId == other.categoryId &&
        spentOn == other.spentOn &&
        amount == other.amount &&
        currency == other.currency &&
        exchangeRate == other.exchangeRate &&
        baseAmount == other.baseAmount &&
        splitMethod == other.splitMethod &&
        note == other.note &&
        payers == other.payers &&
        shares == other.shares;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, title.hashCode);
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jc(_$hash, spentOn.hashCode);
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jc(_$hash, currency.hashCode);
    _$hash = $jc(_$hash, exchangeRate.hashCode);
    _$hash = $jc(_$hash, baseAmount.hashCode);
    _$hash = $jc(_$hash, splitMethod.hashCode);
    _$hash = $jc(_$hash, note.hashCode);
    _$hash = $jc(_$hash, payers.hashCode);
    _$hash = $jc(_$hash, shares.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SnapshotResponseOneOf3')
          ..add('type', type)
          ..add('title', title)
          ..add('categoryId', categoryId)
          ..add('spentOn', spentOn)
          ..add('amount', amount)
          ..add('currency', currency)
          ..add('exchangeRate', exchangeRate)
          ..add('baseAmount', baseAmount)
          ..add('splitMethod', splitMethod)
          ..add('note', note)
          ..add('payers', payers)
          ..add('shares', shares))
        .toString();
  }
}

class SnapshotResponseOneOf3Builder
    implements
        Builder<SnapshotResponseOneOf3, SnapshotResponseOneOf3Builder>,
        ExpenseSnapshotResponseBuilder {
  _$SnapshotResponseOneOf3? _$v;

  SnapshotResponseOneOf3TypeEnum? _type;
  SnapshotResponseOneOf3TypeEnum? get type => _$this._type;
  set type(covariant SnapshotResponseOneOf3TypeEnum? type) =>
      _$this._type = type;

  String? _title;
  String? get title => _$this._title;
  set title(covariant String? title) => _$this._title = title;

  String? _categoryId;
  String? get categoryId => _$this._categoryId;
  set categoryId(covariant String? categoryId) =>
      _$this._categoryId = categoryId;

  Date? _spentOn;
  Date? get spentOn => _$this._spentOn;
  set spentOn(covariant Date? spentOn) => _$this._spentOn = spentOn;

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

  SplitMethod? _splitMethod;
  SplitMethod? get splitMethod => _$this._splitMethod;
  set splitMethod(covariant SplitMethod? splitMethod) =>
      _$this._splitMethod = splitMethod;

  String? _note;
  String? get note => _$this._note;
  set note(covariant String? note) => _$this._note = note;

  ListBuilder<SnapshotPayerResponse>? _payers;
  ListBuilder<SnapshotPayerResponse> get payers =>
      _$this._payers ??= ListBuilder<SnapshotPayerResponse>();
  set payers(covariant ListBuilder<SnapshotPayerResponse>? payers) =>
      _$this._payers = payers;

  ListBuilder<SnapshotShareResponse>? _shares;
  ListBuilder<SnapshotShareResponse> get shares =>
      _$this._shares ??= ListBuilder<SnapshotShareResponse>();
  set shares(covariant ListBuilder<SnapshotShareResponse>? shares) =>
      _$this._shares = shares;

  SnapshotResponseOneOf3Builder() {
    SnapshotResponseOneOf3._defaults(this);
  }

  SnapshotResponseOneOf3Builder get _$this {
    final $v = _$v;
    if ($v != null) {
      _type = $v.type;
      _title = $v.title;
      _categoryId = $v.categoryId;
      _spentOn = $v.spentOn;
      _amount = $v.amount;
      _currency = $v.currency;
      _exchangeRate = $v.exchangeRate;
      _baseAmount = $v.baseAmount;
      _splitMethod = $v.splitMethod;
      _note = $v.note;
      _payers = $v.payers.toBuilder();
      _shares = $v.shares.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant SnapshotResponseOneOf3 other) {
    _$v = other as _$SnapshotResponseOneOf3;
  }

  @override
  void update(void Function(SnapshotResponseOneOf3Builder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SnapshotResponseOneOf3 build() => _build();

  _$SnapshotResponseOneOf3 _build() {
    _$SnapshotResponseOneOf3 _$result;
    try {
      _$result =
          _$v ??
          _$SnapshotResponseOneOf3._(
            type: BuiltValueNullFieldError.checkNotNull(
              type,
              r'SnapshotResponseOneOf3',
              'type',
            ),
            title: BuiltValueNullFieldError.checkNotNull(
              title,
              r'SnapshotResponseOneOf3',
              'title',
            ),
            categoryId: categoryId,
            spentOn: BuiltValueNullFieldError.checkNotNull(
              spentOn,
              r'SnapshotResponseOneOf3',
              'spentOn',
            ),
            amount: BuiltValueNullFieldError.checkNotNull(
              amount,
              r'SnapshotResponseOneOf3',
              'amount',
            ),
            currency: BuiltValueNullFieldError.checkNotNull(
              currency,
              r'SnapshotResponseOneOf3',
              'currency',
            ),
            exchangeRate: exchangeRate,
            baseAmount: BuiltValueNullFieldError.checkNotNull(
              baseAmount,
              r'SnapshotResponseOneOf3',
              'baseAmount',
            ),
            splitMethod: BuiltValueNullFieldError.checkNotNull(
              splitMethod,
              r'SnapshotResponseOneOf3',
              'splitMethod',
            ),
            note: note,
            payers: payers.build(),
            shares: shares.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'payers';
        payers.build();
        _$failedField = 'shares';
        shares.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'SnapshotResponseOneOf3',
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
