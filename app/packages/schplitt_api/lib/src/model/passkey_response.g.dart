// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'passkey_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$PasskeyResponse extends PasskeyResponse {
  @override
  final String id;
  @override
  final String? name;
  @override
  final DateTime? createdAt;
  @override
  final BuiltMap<String, String> deletionParameters;

  factory _$PasskeyResponse([void Function(PasskeyResponseBuilder)? updates]) =>
      (PasskeyResponseBuilder()..update(updates))._build();

  _$PasskeyResponse._({
    required this.id,
    this.name,
    this.createdAt,
    required this.deletionParameters,
  }) : super._();
  @override
  PasskeyResponse rebuild(void Function(PasskeyResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  PasskeyResponseBuilder toBuilder() => PasskeyResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is PasskeyResponse &&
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
    return (newBuiltValueToStringHelper(r'PasskeyResponse')
          ..add('id', id)
          ..add('name', name)
          ..add('createdAt', createdAt)
          ..add('deletionParameters', deletionParameters))
        .toString();
  }
}

class PasskeyResponseBuilder
    implements Builder<PasskeyResponse, PasskeyResponseBuilder> {
  _$PasskeyResponse? _$v;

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

  PasskeyResponseBuilder() {
    PasskeyResponse._defaults(this);
  }

  PasskeyResponseBuilder get _$this {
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
  void replace(PasskeyResponse other) {
    _$v = other as _$PasskeyResponse;
  }

  @override
  void update(void Function(PasskeyResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  PasskeyResponse build() => _build();

  _$PasskeyResponse _build() {
    _$PasskeyResponse _$result;
    try {
      _$result =
          _$v ??
          _$PasskeyResponse._(
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'PasskeyResponse',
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
          r'PasskeyResponse',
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
