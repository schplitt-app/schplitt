// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'entry_page_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$EntryPageResponse extends EntryPageResponse {
  @override
  final BuiltList<EntryResponse> entries;
  @override
  final String? nextCursor;

  factory _$EntryPageResponse([
    void Function(EntryPageResponseBuilder)? updates,
  ]) => (EntryPageResponseBuilder()..update(updates))._build();

  _$EntryPageResponse._({required this.entries, this.nextCursor}) : super._();
  @override
  EntryPageResponse rebuild(void Function(EntryPageResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  EntryPageResponseBuilder toBuilder() =>
      EntryPageResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is EntryPageResponse &&
        entries == other.entries &&
        nextCursor == other.nextCursor;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, entries.hashCode);
    _$hash = $jc(_$hash, nextCursor.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'EntryPageResponse')
          ..add('entries', entries)
          ..add('nextCursor', nextCursor))
        .toString();
  }
}

class EntryPageResponseBuilder
    implements Builder<EntryPageResponse, EntryPageResponseBuilder> {
  _$EntryPageResponse? _$v;

  ListBuilder<EntryResponse>? _entries;
  ListBuilder<EntryResponse> get entries =>
      _$this._entries ??= ListBuilder<EntryResponse>();
  set entries(ListBuilder<EntryResponse>? entries) => _$this._entries = entries;

  String? _nextCursor;
  String? get nextCursor => _$this._nextCursor;
  set nextCursor(String? nextCursor) => _$this._nextCursor = nextCursor;

  EntryPageResponseBuilder() {
    EntryPageResponse._defaults(this);
  }

  EntryPageResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _entries = $v.entries.toBuilder();
      _nextCursor = $v.nextCursor;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(EntryPageResponse other) {
    _$v = other as _$EntryPageResponse;
  }

  @override
  void update(void Function(EntryPageResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  EntryPageResponse build() => _build();

  _$EntryPageResponse _build() {
    _$EntryPageResponse _$result;
    try {
      _$result =
          _$v ??
          _$EntryPageResponse._(
            entries: entries.build(),
            nextCursor: nextCursor,
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'entries';
        entries.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'EntryPageResponse',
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
