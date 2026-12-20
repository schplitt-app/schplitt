// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'totp_app_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$TotpAppResponse extends TotpAppResponse {
  @override
  final String id;
  @override
  final String? name;
  @override
  final DateTime? createdAt;
  @override
  final BuiltMap<String, String> deletionParameters;

  factory _$TotpAppResponse([void Function(TotpAppResponseBuilder)? updates]) =>
      (TotpAppResponseBuilder()..update(updates))._build();

  _$TotpAppResponse._({
    required this.id,
    this.name,
    this.createdAt,
    required this.deletionParameters,
  }) : super._();
  @override
  TotpAppResponse rebuild(void Function(TotpAppResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  TotpAppResponseBuilder toBuilder() => TotpAppResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is TotpAppResponse &&
        id == other.id &&
        name == other.name &&
        createdAt == other.createdAt &&
        deletionParameters == other.deletionParameters;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, createdAt.hashCode);
    _$hash = $jc(_$hash, deletionParameters.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'TotpAppResponse')
          ..add('id', id)
          ..add('name', name)
          ..add('createdAt', createdAt)
          ..add('deletionParameters', deletionParameters))
        .toString();
  }
}

class TotpAppResponseBuilder
    implements Builder<TotpAppResponse, TotpAppResponseBuilder> {
  _$TotpAppResponse? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  DateTime? _createdAt;
  DateTime? get createdAt => _$this._createdAt;
  set createdAt(DateTime? createdAt) => _$this._createdAt = createdAt;

  MapBuilder<String, String>? _deletionParameters;
  MapBuilder<String, String> get deletionParameters =>
      _$this._deletionParameters ??= MapBuilder<String, String>();
  set deletionParameters(MapBuilder<String, String>? deletionParameters) =>
      _$this._deletionParameters = deletionParameters;

  TotpAppResponseBuilder() {
    TotpAppResponse._defaults(this);
  }

  TotpAppResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _name = $v.name;
      _createdAt = $v.createdAt;
      _deletionParameters = $v.deletionParameters.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(TotpAppResponse other) {
    _$v = other as _$TotpAppResponse;
  }

  @override
  void update(void Function(TotpAppResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  TotpAppResponse build() => _build();

  _$TotpAppResponse _build() {
    _$TotpAppResponse _$result;
    try {
      _$result =
          _$v ??
          _$TotpAppResponse._(
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'TotpAppResponse',
              'id',
            ),
            name: name,
            createdAt: createdAt,
            deletionParameters: deletionParameters.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'deletionParameters';
        deletionParameters.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'TotpAppResponse',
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
