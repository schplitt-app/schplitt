// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'receipt_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ReceiptResponse extends ReceiptResponse {
  @override
  final String id;
  @override
  final String expenseId;
  @override
  final String mediaType;
  @override
  final int size;
  @override
  final String sha256;
  @override
  final String? createdBy;
  @override
  final int version;

  factory _$ReceiptResponse([void Function(ReceiptResponseBuilder)? updates]) =>
      (ReceiptResponseBuilder()..update(updates))._build();

  _$ReceiptResponse._({
    required this.id,
    required this.expenseId,
    required this.mediaType,
    required this.size,
    required this.sha256,
    this.createdBy,
    required this.version,
  }) : super._();
  @override
  ReceiptResponse rebuild(void Function(ReceiptResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ReceiptResponseBuilder toBuilder() => ReceiptResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ReceiptResponse &&
        id == other.id &&
        expenseId == other.expenseId &&
        mediaType == other.mediaType &&
        size == other.size &&
        sha256 == other.sha256 &&
        createdBy == other.createdBy &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, expenseId.hashCode);
    _$hash = $jc(_$hash, mediaType.hashCode);
    _$hash = $jc(_$hash, size.hashCode);
    _$hash = $jc(_$hash, sha256.hashCode);
    _$hash = $jc(_$hash, createdBy.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ReceiptResponse')
          ..add('id', id)
          ..add('expenseId', expenseId)
          ..add('mediaType', mediaType)
          ..add('size', size)
          ..add('sha256', sha256)
          ..add('createdBy', createdBy)
          ..add('version', version))
        .toString();
  }
}

class ReceiptResponseBuilder
    implements Builder<ReceiptResponse, ReceiptResponseBuilder> {
  _$ReceiptResponse? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _expenseId;
  String? get expenseId => _$this._expenseId;
  set expenseId(String? expenseId) => _$this._expenseId = expenseId;

  String? _mediaType;
  String? get mediaType => _$this._mediaType;
  set mediaType(String? mediaType) => _$this._mediaType = mediaType;

  int? _size;
  int? get size => _$this._size;
  set size(int? size) => _$this._size = size;

  String? _sha256;
  String? get sha256 => _$this._sha256;
  set sha256(String? sha256) => _$this._sha256 = sha256;

  String? _createdBy;
  String? get createdBy => _$this._createdBy;
  set createdBy(String? createdBy) => _$this._createdBy = createdBy;

  int? _version;
  int? get version => _$this._version;
  set version(int? version) => _$this._version = version;

  ReceiptResponseBuilder() {
    ReceiptResponse._defaults(this);
  }

  ReceiptResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _expenseId = $v.expenseId;
      _mediaType = $v.mediaType;
      _size = $v.size;
      _sha256 = $v.sha256;
      _createdBy = $v.createdBy;
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ReceiptResponse other) {
    _$v = other as _$ReceiptResponse;
  }

  @override
  void update(void Function(ReceiptResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ReceiptResponse build() => _build();

  _$ReceiptResponse _build() {
    final _$result =
        _$v ??
        _$ReceiptResponse._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'ReceiptResponse',
            'id',
          ),
          expenseId: BuiltValueNullFieldError.checkNotNull(
            expenseId,
            r'ReceiptResponse',
            'expenseId',
          ),
          mediaType: BuiltValueNullFieldError.checkNotNull(
            mediaType,
            r'ReceiptResponse',
            'mediaType',
          ),
          size: BuiltValueNullFieldError.checkNotNull(
            size,
            r'ReceiptResponse',
            'size',
          ),
          sha256: BuiltValueNullFieldError.checkNotNull(
            sha256,
            r'ReceiptResponse',
            'sha256',
          ),
          createdBy: createdBy,
          version: BuiltValueNullFieldError.checkNotNull(
            version,
            r'ReceiptResponse',
            'version',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
