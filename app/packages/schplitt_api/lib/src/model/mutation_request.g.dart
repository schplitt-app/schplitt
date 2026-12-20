// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mutation_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const MutationRequestTypeEnum _$mutationRequestTypeEnum_createExpense =
    const MutationRequestTypeEnum._('createExpense');
const MutationRequestTypeEnum _$mutationRequestTypeEnum_updateExpense =
    const MutationRequestTypeEnum._('updateExpense');
const MutationRequestTypeEnum _$mutationRequestTypeEnum_deleteExpense =
    const MutationRequestTypeEnum._('deleteExpense');
const MutationRequestTypeEnum _$mutationRequestTypeEnum_createPayment =
    const MutationRequestTypeEnum._('createPayment');
const MutationRequestTypeEnum _$mutationRequestTypeEnum_updatePayment =
    const MutationRequestTypeEnum._('updatePayment');
const MutationRequestTypeEnum _$mutationRequestTypeEnum_deletePayment =
    const MutationRequestTypeEnum._('deletePayment');
const MutationRequestTypeEnum _$mutationRequestTypeEnum_addCategory =
    const MutationRequestTypeEnum._('addCategory');
const MutationRequestTypeEnum _$mutationRequestTypeEnum_renameCategory =
    const MutationRequestTypeEnum._('renameCategory');
const MutationRequestTypeEnum _$mutationRequestTypeEnum_deleteCategory =
    const MutationRequestTypeEnum._('deleteCategory');
const MutationRequestTypeEnum _$mutationRequestTypeEnum_addPlaceholder =
    const MutationRequestTypeEnum._('addPlaceholder');
const MutationRequestTypeEnum _$mutationRequestTypeEnum_deleteReceipt =
    const MutationRequestTypeEnum._('deleteReceipt');
const MutationRequestTypeEnum _$mutationRequestTypeEnum_removeMember =
    const MutationRequestTypeEnum._('removeMember');
const MutationRequestTypeEnum _$mutationRequestTypeEnum_restoreCategory =
    const MutationRequestTypeEnum._('restoreCategory');

MutationRequestTypeEnum _$mutationRequestTypeEnumValueOf(String name) {
  switch (name) {
    case 'createExpense':
      return _$mutationRequestTypeEnum_createExpense;
    case 'updateExpense':
      return _$mutationRequestTypeEnum_updateExpense;
    case 'deleteExpense':
      return _$mutationRequestTypeEnum_deleteExpense;
    case 'createPayment':
      return _$mutationRequestTypeEnum_createPayment;
    case 'updatePayment':
      return _$mutationRequestTypeEnum_updatePayment;
    case 'deletePayment':
      return _$mutationRequestTypeEnum_deletePayment;
    case 'addCategory':
      return _$mutationRequestTypeEnum_addCategory;
    case 'renameCategory':
      return _$mutationRequestTypeEnum_renameCategory;
    case 'deleteCategory':
      return _$mutationRequestTypeEnum_deleteCategory;
    case 'addPlaceholder':
      return _$mutationRequestTypeEnum_addPlaceholder;
    case 'deleteReceipt':
      return _$mutationRequestTypeEnum_deleteReceipt;
    case 'removeMember':
      return _$mutationRequestTypeEnum_removeMember;
    case 'restoreCategory':
      return _$mutationRequestTypeEnum_restoreCategory;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<MutationRequestTypeEnum> _$mutationRequestTypeEnumValues =
    BuiltSet<MutationRequestTypeEnum>(const <MutationRequestTypeEnum>[
      _$mutationRequestTypeEnum_createExpense,
      _$mutationRequestTypeEnum_updateExpense,
      _$mutationRequestTypeEnum_deleteExpense,
      _$mutationRequestTypeEnum_createPayment,
      _$mutationRequestTypeEnum_updatePayment,
      _$mutationRequestTypeEnum_deletePayment,
      _$mutationRequestTypeEnum_addCategory,
      _$mutationRequestTypeEnum_renameCategory,
      _$mutationRequestTypeEnum_deleteCategory,
      _$mutationRequestTypeEnum_addPlaceholder,
      _$mutationRequestTypeEnum_deleteReceipt,
      _$mutationRequestTypeEnum_removeMember,
      _$mutationRequestTypeEnum_restoreCategory,
    ]);

Serializer<MutationRequestTypeEnum> _$mutationRequestTypeEnumSerializer =
    _$MutationRequestTypeEnumSerializer();

class _$MutationRequestTypeEnumSerializer
    implements PrimitiveSerializer<MutationRequestTypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'createExpense': 'createExpense',
    'updateExpense': 'updateExpense',
    'deleteExpense': 'deleteExpense',
    'createPayment': 'createPayment',
    'updatePayment': 'updatePayment',
    'deletePayment': 'deletePayment',
    'addCategory': 'addCategory',
    'renameCategory': 'renameCategory',
    'deleteCategory': 'deleteCategory',
    'addPlaceholder': 'addPlaceholder',
    'deleteReceipt': 'deleteReceipt',
    'removeMember': 'removeMember',
    'restoreCategory': 'restoreCategory',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'createExpense': 'createExpense',
    'updateExpense': 'updateExpense',
    'deleteExpense': 'deleteExpense',
    'createPayment': 'createPayment',
    'updatePayment': 'updatePayment',
    'deletePayment': 'deletePayment',
    'addCategory': 'addCategory',
    'renameCategory': 'renameCategory',
    'deleteCategory': 'deleteCategory',
    'addPlaceholder': 'addPlaceholder',
    'deleteReceipt': 'deleteReceipt',
    'removeMember': 'removeMember',
    'restoreCategory': 'restoreCategory',
  };

  @override
  final Iterable<Type> types = const <Type>[MutationRequestTypeEnum];
  @override
  final String wireName = 'MutationRequestTypeEnum';

  @override
  Object serialize(
    Serializers serializers,
    MutationRequestTypeEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  MutationRequestTypeEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => MutationRequestTypeEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$MutationRequest extends MutationRequest {
  @override
  final OneOf oneOf;

  factory _$MutationRequest([void Function(MutationRequestBuilder)? updates]) =>
      (MutationRequestBuilder()..update(updates))._build();

  _$MutationRequest._({required this.oneOf}) : super._();
  @override
  MutationRequest rebuild(void Function(MutationRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  MutationRequestBuilder toBuilder() => MutationRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MutationRequest && oneOf == other.oneOf;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, oneOf.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(
      r'MutationRequest',
    )..add('oneOf', oneOf)).toString();
  }
}

class MutationRequestBuilder
    implements Builder<MutationRequest, MutationRequestBuilder> {
  _$MutationRequest? _$v;

  OneOf? _oneOf;
  OneOf? get oneOf => _$this._oneOf;
  set oneOf(OneOf? oneOf) => _$this._oneOf = oneOf;

  MutationRequestBuilder() {
    MutationRequest._defaults(this);
  }

  MutationRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _oneOf = $v.oneOf;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(MutationRequest other) {
    _$v = other as _$MutationRequest;
  }

  @override
  void update(void Function(MutationRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MutationRequest build() => _build();

  _$MutationRequest _build() {
    final _$result =
        _$v ??
        _$MutationRequest._(
          oneOf: BuiltValueNullFieldError.checkNotNull(
            oneOf,
            r'MutationRequest',
            'oneOf',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
