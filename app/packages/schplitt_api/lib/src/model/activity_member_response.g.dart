// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_member_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ActivityMemberResponse extends ActivityMemberResponse {
  @override
  final String id;
  @override
  final String displayName;
  @override
  final bool removed;

  factory _$ActivityMemberResponse([
    void Function(ActivityMemberResponseBuilder)? updates,
  ]) => (ActivityMemberResponseBuilder()..update(updates))._build();

  _$ActivityMemberResponse._({
    required this.id,
    required this.displayName,
    required this.removed,
  }) : super._();
  @override
  ActivityMemberResponse rebuild(
    void Function(ActivityMemberResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  ActivityMemberResponseBuilder toBuilder() =>
      ActivityMemberResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ActivityMemberResponse &&
        id == other.id &&
        displayName == other.displayName &&
        removed == other.removed;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, displayName.hashCode);
    _$hash = $jc(_$hash, removed.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ActivityMemberResponse')
          ..add('id', id)
          ..add('displayName', displayName)
          ..add('removed', removed))
        .toString();
  }
}

class ActivityMemberResponseBuilder
    implements Builder<ActivityMemberResponse, ActivityMemberResponseBuilder> {
  _$ActivityMemberResponse? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _displayName;
  String? get displayName => _$this._displayName;
  set displayName(String? displayName) => _$this._displayName = displayName;

  bool? _removed;
  bool? get removed => _$this._removed;
  set removed(bool? removed) => _$this._removed = removed;

  ActivityMemberResponseBuilder() {
    ActivityMemberResponse._defaults(this);
  }

  ActivityMemberResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _displayName = $v.displayName;
      _removed = $v.removed;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ActivityMemberResponse other) {
    _$v = other as _$ActivityMemberResponse;
  }

  @override
  void update(void Function(ActivityMemberResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ActivityMemberResponse build() => _build();

  _$ActivityMemberResponse _build() {
    final _$result =
        _$v ??
        _$ActivityMemberResponse._(
          id: BuiltValueNullFieldError.checkNotNull(
            id,
            r'ActivityMemberResponse',
            'id',
          ),
          displayName: BuiltValueNullFieldError.checkNotNull(
            displayName,
            r'ActivityMemberResponse',
            'displayName',
          ),
          removed: BuiltValueNullFieldError.checkNotNull(
            removed,
            r'ActivityMemberResponse',
            'removed',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
